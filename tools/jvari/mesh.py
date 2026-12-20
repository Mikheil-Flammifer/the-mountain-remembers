"""Single-surface glTF writer for the Jvari exterior. Y up, front faces CCW."""
import base64
import json
import math
import numpy as np
from material import WALL_SCALE, TILE_SCALE, SIZE

UP = np.array([0.,1.,0.])
STONE, TRIM, TILE, WOOD = range(4)


def uv_patch(kind, uv, seed):
    a = np.array(uv, dtype=float)
    a -= a.min(axis=0)
    # Anchor the top left of a local drawing in an unused margin of its
    # atlas quadrant. V increases downwards, including on the roof.
    x,y,w,h,scale = [(0,0,1536,1536,WALL_SCALE), (1536,0,512,1024,88),
                     (0,1536,1536,512,TILE_SCALE), (1536,1024,512,1024,155)][kind]
    a *= scale
    a *= np.minimum(1., (np.array([w,h])-36)/np.maximum(a.max(axis=0),1))
    margin = np.array([w,h])-36-a.max(axis=0)
    return (a + [x+18,y+18] + margin * [(seed*.618)%1,(seed*.373)%1])/SIZE


class Mesh:
    def __init__(self, lod):
        self.lod = lod
        self.vertices = {}
        self.indices = []
        self.serial = 0

    def face(self, points, tone=1., kind=TRIM, uv=None, seed=None):
        a = np.array(points)
        u = a[1]-a[0]
        n = np.cross(u,a[2]-a[0])
        if np.linalg.norm(n) < 1e-7:
            return
        n /= np.linalg.norm(n)
        if uv is None:
            u /= np.linalg.norm(u)
            v = np.cross(u,n)
            uv = np.stack((a@u,a@v),axis=1)
        self.serial += 1
        tex = uv if kind is None else uv_patch(kind,uv,self.serial if seed is None else seed)
        assert np.min(tex) >= 0 and np.max(tex) <= 1, "UV outside atlas"
        ids = []
        shades = np.broadcast_to(tone,(len(a),))
        for p,t,c in zip(a,tex,shades):
            key = (*p,*n,*t,c)
            ids.append(self.vertices.setdefault(key,len(self.vertices)))
        for i in range(2,len(ids)):
            self.indices.extend([ids[0],ids[i-1],ids[i]])

    def save(self, path, credit):
        data = np.array(list(self.vertices))
        # Match the scan's slight azimuth and the offset of its drum relative
        # to the cropped foundation. Keep the existing scene origin.
        c,s = math.cos(.05),math.sin(.05)
        for k in [0,3]:
            data[:,[k,k+2]] = data[:,[k,k+2]] @ np.array([[c,-s],[s,c]])
        data[:,0] += .42
        data[:,2] += .08
        raw = bytearray()
        views, accessors = [], []
        def add(values, component, shape, normalized=False):
            dtype = {5126:'<f4',5123:'<u2',5121:'u1'}[component]
            values = np.array(values,dtype=dtype)
            raw.extend(bytes((-len(raw))%4))
            views.append(dict(buffer=0,byteOffset=len(raw),byteLength=values.nbytes))
            raw.extend(values.tobytes())
            spec = dict(bufferView=len(views)-1, componentType=component,count=len(values),type=shape)
            if normalized:
                spec['normalized'] = True
            if not accessors:
                spec.update(min=values.min(axis=0).tolist(),max=values.max(axis=0).tolist())
            accessors.append(spec)
            return len(accessors)-1
        assert len(data) < 65536
        rgb = np.repeat(np.clip(data[:,8:9],0,1),3,axis=1)
        color = np.hstack([rgb,np.ones((len(data),1))])
        attrs = dict(POSITION=add(data[:,:3],5126,'VEC3'),NORMAL=add(data[:,3:6],5126,'VEC3'),
                     TEXCOORD_0=add(np.rint(data[:,6:8]*65535),5123,'VEC2',True),
                     COLOR_0=add(np.rint(color*255),5121,'VEC4',True))
        prim = dict(attributes=attrs,indices=add(self.indices,5123,'SCALAR'))
        uri = 'data:application/octet-stream;base64,'+base64.b64encode(raw).decode()
        doc = dict(asset=dict(version='2.0',generator='The Mountain Remembers / Jvari',extras=credit),
                   scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='JvariMesh')],
                   meshes=[dict(primitives=[prim])],buffers=[dict(byteLength=len(raw),uri=uri)],
                   bufferViews=views,accessors=accessors)
        path.write_text(json.dumps(doc,separators=(',',':'))+'\n')
        print(path.name, len(data),'vertices',len(self.indices)//3,'triangles',path.stat().st_size,'bytes')


class Facade:
    """Horizontal baseline from left to right as seen from outside."""
    def __init__(self, mesh, start, end):
        self.mesh = mesh
        a,b = start,end
        self.o = np.array([(a[0]+b[0])*.5,0.,(a[1]+b[1])*.5])
        v = np.array([b[0]-a[0],0.,b[1]-a[1]])
        self.half = np.linalg.norm(v)*.5
        self.u = v/(2*self.half)
        self.n = np.cross(self.u,UP)

    def at(self,x,y,d=0):
        return self.o + self.u*x + UP*y + self.n*d

    def plane(self,xy,d,tone,kind=TRIM):
        self.mesh.face([self.at(x,y,d) for x,y in xy], tone, kind, [(x,-y) for x,y in xy])

    def block(self,x,y,w,h,d,depth,tone,kind=TRIM):
        # Face and four returns. The back vanishes into the wall.
        a,b = x-w*.5,x+w*.5
        l,r = y-h*.5,y+h*.5
        p = [(a,l),(b,l),(b,r),(a,r)]
        self.plane(p,d,tone,kind)
        if depth>0:
            self.reveal(p+[p[0]],d-depth,d,tone*.86,kind)

    def reveal(self,xy,d0,d1,tone,kind=TRIM):
        for a,b in zip(xy,xy[1:]):
            self.mesh.face([self.at(*a,d0),self.at(*b,d0),self.at(*b,d1),self.at(*a,d1)],tone,kind)

    def wall(self,base,top,tone=1.,offset=0):
        w = self.half
        levels = [(base,.39),(base+.35,.62),(base+1.36,.92),(top-.68,.97),(top,.46)]
        if self.mesh.lod==2 or top-base<2.2:
            levels = [(base,.63),(top,.82)]
        # Align bed joints around the corners. The drum has its own first course.
        origin = 11.65 if base>11 else -.48
        width = min(1480, 2*w*WALL_SCALE)
        left = 23 + (abs(self.o[0]*.617+self.o[2]*.817)%1)*(1480-width)
        for (l,c),(r,e) in zip(levels,levels[1:]):
            xy = [(-w,l),(w,l),(w,r),(-w,r)]
            p = [self.at(x,y,offset) for x,y in xy]
            uv = [((left+(x+w)*width/(2*w))/SIZE,(1502-(y-origin)*WALL_SCALE)/SIZE) for x,y in xy]
            self.mesh.face(p,np.array([c,c,e,e])*tone,None,uv)

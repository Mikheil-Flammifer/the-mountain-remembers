"""Bake Beltistsikhe from the measured plan. Run with Python, NumPy, SciPy and Pillow.

See docs/technical/bebristsikhe.md for the scan alignment, evidence and conjectures.
Plan coordinates are metres east and south. Mesh coordinates are glTF Y-up.
"""
import json
from math import ceil, cos, sin, pi
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

OUT = Path(__file__).resolve().parents[1] / "assets/environments/bebristsikhe"
OUT.mkdir(parents=True, exist_ok=True)


def masonry():
    """Tileable lime mortar, broken sandstone courses and painted edge highlights."""
    rng = np.random.default_rng(1647)
    y, x = np.mgrid[:1024, :1024]

    def field(n):
        return map_coordinates(rng.normal(size=(n,n)), [y*n/1024, x*n/1024],
                               order=3, mode='grid-wrap')

    grain = field(247)*3 + field(92)*5 + field(31)*6 + field(8)*5 + field(3)*3
    u = (x + 4*field(17) + 1.6*field(81) + .7*field(240)) % 1024
    v = (y + 3*field(15) + 1.4*field(65) + .6*field(212)) % 1024
    base = np.zeros((1024,1024,3))
    rows = np.cumsum([0]+list(rng.uniform(33,68,21)))
    rows *= 1024/rows[-1]
    for lo, hi in zip(rows,rows[1:]):
        mask = (v>=lo)&(v<hi)
        h = hi-lo
        a = (u[mask]+rng.uniform(0,1024))%1024
        b = v[mask]-lo
        cuts = np.cumsum([0]+list(rng.uniform(38,131,rng.integers(10,16))))
        cuts *= 1024/cuts[-1]
        k = np.searchsorted(cuts,a,side='right')-1
        w = np.diff(cuts)[k]
        dx, dy = a-cuts[k]-w/2, b-h/2
        r = rng.uniform(4,15,len(cuts))[k]
        qx,qy = w/2-abs(dx), h/2-abs(dy)
        edge = np.minimum(np.minimum(qx,qy),r-np.hypot(np.maximum(r-qx,0),np.maximum(r-qy,0)))
        colors = np.array([[189,164,129],[173,152,127],[163,145,122],[187,164,135],
                           [147,140,125],[175,152,119],[198,177,143],[167,148,128]])
        stone = colors[rng.integers(0,len(colors),len(cuts))[k]].astype(float)
        stone += (np.clip(1-edge/9,0,1)*(-22-32*dy/h-17*dx/w))[:,None]
        stone += (np.exp(-((edge-6)/3)**2)*np.maximum(0,-dy/h)*43)[:,None]
        mix = np.clip((edge-1.4)/1.7,0,1)[:,None]
        base[mask] = stone*mix+(1-mix)*[112,99,83]
    tex = np.clip(base+grain[:,:,None]+rng.normal(0,3,x.shape)[:,:,None],0,255)
    Image.fromarray(tex.astype('uint8')).save(OUT/'schist.webp',quality=88)


def unit(v):
    return v / np.linalg.norm(v)


def at(p,h):
    return np.array([p[0],h,p[1]])


def pairs(points):
    return zip(points,points[1:]+points[:1])


def axis(a,b):
    u = unit(np.subtract(b,a))
    return u, np.array([u[1],-u[0]])


STONE = (1,1,1)
CORNICE = (1.15,1.15,1.1)
OAK = (.42,.28,.19)
IRON = (.10,.105,.11)
TILE = (1.04,.47,.30)
DARK = (.035,.03,.025)
# Rounded rectangular main towers. Keep the flat courtyard returns and splayed corners.
KEEP = [(-14.3,10.7),(-22.9,9.75),(-25.4,9),(-26.5,7.4),(-26.9,4.1),
        (-26.6,1),(-25.5,-1.4),(-23.8,-2.35),(-21.7,-2.45),(-12.8,-.8)]
NORTH = [(2,-15.3),(6.5,-23.5),(7.9,-25.15),(10.1,-25.9),(12.8,-25.55),
         (16.4,-24.25),(18.15,-22.6),(18.4,-20.65),(14.1,-12.25)]
EAST = [(15.6,13.45),(17.55,8.2),(24.35,11.25),(22.9,14.55),(21.7,15.65),(19.9,15.65)]
LOWER = [(15.7,24.7),(22.3,23.7),(23.3,30.0),(16.7,31.0)]
WEST_WALL = [(-14,.6),(-6.3,-.95),(-1.8,-5.2),(3.1,-16.0)]
RIVER_WALL = [(12.4,-13.9),(7.9,-5.05),(13.0,1.8),(24.9,9.45),(23,12)]
SOUTH_WALL = [(-16,9.85),(-10,9.8),(-3,10.8),(3,10.8),(18,13.3)]
OUTER_WALL = [(-19,8.7),(-12,17.8),(-3,26),(3,26),(19,27.9),(22,14)]
# Separate floor polygons, meeting on the line z=11, leave the entry clear.
COURT = [(-19,8.7), *WEST_WALL, (8,-20), *RIVER_WALL, (22,13), (3,11),(-3,11)]
BAILEY = [(-19,8.7),(-3,11),(3,11),(22,13),(19,27.9),(3,26),(-3,26),(-12,17.8)]


def grade(z):
    return .07+min(3.0,max(0,(24-z)*3/13))


class Model:
    def __init__(self, detail):
        self.detail = detail
        self.rng = Random(173)
        self.verts, self.indices, self.solids = [], [], []

    def face(self, pts, color=STONE, normal=None, solid=False, shade=1):
        p = np.array(pts)
        n = np.cross(p[1]-p[0], p[2]-p[0])
        if np.linalg.norm(n)<1.e-7:
            return
        if normal is not None and np.dot(normal,n)<0:
            p = p[::-1]
            n = -n
        n = unit(n)
        first = len(self.verts)
        for v in p:
            x,y,z = v
            if abs(n[1])>.71:
                uv = (x/6.4,z/6.4)
            else:
                uv = ((x*n[2]-z*n[0])/6.4,-y/6.4)
            if color == TILE:
                uv = (.40+x*.001,.47+z*.001)
            elif color in (OAK,IRON,DARK):
                uv = (uv[0]*.12,uv[1]*.05)
            bounce = .64+.36*min(1,max(0,(y-grade(z)+.2)/3.2))
            albedo = np.minimum(1,np.array(color)*shade*bounce*.86)
            self.verts.append((*v,*n,*uv,*albedo,1.0))
        for j in range(1,len(p)-1):
            self.indices.extend([first,first+j,first+j+1])
            if solid:
                self.solids.extend([p[0],p[j+1],p[j]])

    def block(self,a,b,low,high,width,color=STONE,solid=False,shade=1):
        # Centerline with closed ends, for beams, wall spans and projecting stones.
        _,v = axis(a,b)
        r = v*width*.5
        self.prism([a+r,b+r,b-r,a-r],low,high,color,solid,shade)

    def prism(self,pts,low,high,color=STONE,solid=False,shade=1):
        for a,b in pairs(pts):
            self.face([at(a,low),at(b,low),at(b,high),at(a,high)],color,
                      at(axis(a,b)[1],0),solid,shade)
        self.face([at(p,high) for p in pts],color,[0,1,0],solid,shade)
        if low>0:
            self.face([at(p,low) for p in pts],color,[0,-1,0],False,.47*shade)

    def floor(self,poly,center):
        # Split each triangle along both changes of grade.
        for a,b in pairs(poly):
            for low,high in [(-40,11),(11,24),(24,40)]:
                pts = list(map(np.array,[a,b,center]))
                for z,d in [(low,1),(high,-1)]:
                    keep = []
                    for p,q in pairs(pts):
                        if d*(p[1]-z)>=0:
                            keep.append(p)
                        if (q[1]-z)*(p[1]-z)<0:
                            keep.append(p+(q-p)*(z-p[1])/(q[1]-p[1]))
                    pts = keep
                if len(pts)>=3:
                    self.face([at(p,grade(p[1])) for p in pts],(.85,.8,.71),[0,1,0],True)

    def slit(self,p,u,v,h,w=.31,ht=1.23):
        # Inset dark slit and flared reveals inside a projecting stone surround.
        front = p+v*.16
        def corners(c,r,k):
            return [at(c+u*i*r,h+j*k) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        inner = corners(p+v*.018,w/2,ht/2)
        self.face(inner,DARK,at(v,0))
        if not self.detail:
            return
        rim = corners(front,w/2+.09,ht/2+.07)
        outer = corners(front,w/2+.29,ht/2+.25)
        back = corners(p-v*.02,w/2+.29,ht/2+.25)
        for i in range(4):
            j = (i+1)%4
            self.face([inner[i],inner[j],rim[j],rim[i]],STONE,at(v,0),shade=.44)
            self.face([rim[i],rim[j],outer[j],outer[i]],CORNICE,at(v,0))
            self.face([outer[i],outer[j],back[j],back[i]],STONE,shade=.72)
        self.block(front-u*(w/2+.37),front+u*(w/2+.37),h+ht/2+.1,h+ht/2+.32,.19,CORNICE)

    def wall(self,points,height,width,gate=-1):
        for i,(a,b) in enumerate(zip(points,points[1:])):
            a,b = np.array(a),np.array(b)
            u,v = axis(a,b)
            if i==gate:
                self.gate(a[1],grade(a[1]),height,width)
                continue
            length = np.linalg.norm(b-a)
            self.block(a-u*.22,b+u*.22,-1,height,width,solid=True)
            if self.detail:
                self.block(a-u*.21,b+u*.21,height-.23,height+.04,width+.17,CORNICE)
            count = max(1,round(length/2.13))
            for j in range(count):
                p = a+u*(j+.5)*length/count
                rise = self.rng.uniform(.69,1.04)
                self.block(p-u*.64,p+u*.64,height,height+rise,width*.71,shade=.97)
                if self.detail:
                    self.block(p-u*.68,p+u*.68,height+rise-.04,height+rise+.095,width*.72+.07,CORNICE)

    def gate(self,z,base,h,depth):
        r = 2.05
        spring = base+2.63
        self.block((-3.3,z),(-r,z),-1,h,depth,solid=True)
        self.block((r,z),(3.3,z),-1,h,depth,solid=True)
        for side in (1,-1):
            edge = z+side*depth/2
            for i in range(15):
                a,b = pi*i/15,pi*(i+1)/15
                def arch(t,radius,d=0):
                    return (radius*cos(t),spring+radius*sin(t),edge+side*d)
                self.face([arch(a,r),arch(b,r),(r*cos(b),h,edge),(r*cos(a),h,edge)],
                          STONE,[0,0,side],True)
                if side==1:
                    self.face([arch(a,r),arch(b,r),arch(b,r,-depth),arch(a,r,-depth)],
                              STONE,[-cos(a),-sin(a),0],True,.51)
                if self.detail:
                    outer = r+(.68 if i==7 else .46)
                    a,b = a+.004,b-.004
                    self.face([arch(a,r-.04,.1),arch(b,r-.04,.1),arch(b,outer,.1),arch(a,outer,.1)],
                              CORNICE,[0,0,side],shade=self.rng.uniform(.79,1.14))
                    self.face([arch(a,r,-.02),arch(a,r-.04,.1),arch(b,r-.04,.1),arch(b,r,-.02)],
                              STONE,[-cos(a),-sin(a),0],shade=.62)
            if self.detail:
                for d in (-1,1):
                    for k in range(8):
                        self.block((d*(r-.02),edge),(d*(r+.44),edge),base+k*.33,
                                   base+k*.33+.318,.21,CORNICE,shade=self.rng.uniform(.86,1.06))
        self.block((-3.32,z),(3.32,z),h-.26,h+.08,depth+.29,CORNICE)
        for x in [-2.55,-.85,.85,2.55]:
            self.block((x-.53,z),(x+.53,z),h,h+.88,depth*.7)
        if self.detail:
            for side in (-1,1):
                # Folded oak leaves and paired iron straps, clear of the player.
                for k in range(9):
                    self.block((side*1.91,z-.94+k*.21),(side*1.91,z-.743+k*.21),base-.17,
                               base+2.62+1.6*sin(k*.18),.13,OAK,shade=self.rng.uniform(.69,1.06))
                for y in [.42,1.72,2.48]:
                    self.block((side*1.83,z-.94),(side*1.83,z+.94),base+y,base+y+.115,.06,IRON)

    def roof(self,pts,h,rise):
        # Low hipped clay covering. The ridge sits slightly off the geometric centre.
        center = np.mean(pts,axis=0)
        eaves = [center+(np.array(p)-center)*1.085 for p in pts]
        ridge = at(center,h+rise)
        for a,b in pairs(eaves):
            self.face([at(a,h),at(b,h),ridge],TILE,[0,1,0],shade=.88)
            if not self.detail:
                continue
            self.block(a,b,h-.21,h,.23,OAK)
            n = max(1,int(np.linalg.norm(b-a)/.32))
            for j in range(n):
                p = a+(b-a)*j/n
                start = at(p,h+.032)
                finish = ridge*.94+start*.06+[0,.026,0]
                edge = at(unit(b-a)*.065,0)
                top = np.array([0,.074,0])
                self.face([start-edge,start+top,finish+top,finish-edge*.2],TILE,[0,1,0],shade=.91)
                self.face([start+edge,start+top,finish+top,finish+edge*.2],TILE,[0,1,0],shade=1.24)
            for j in range(1,8):
                t = j/8
                p,q = at(a,h)*(1-t)+ridge*t, at(b,h)*(1-t)+ridge*t
                self.face([p+[0,.02,0],q+[0,.02,0],q*.98+ridge*.02+[0,.009,0],p*.98+ridge*.02+[0,.009,0]],
                          TILE,[0,1,0],shade=.65)

    def tower(self,poly,h,floors,rise):
        pts = [np.array(p) for p in poly]
        self.prism(pts,-1.2,h,solid=True)
        for a,b in pairs(pts):
            u,v = axis(a,b)
            length = np.linalg.norm(b-a)
            if self.detail:
                self.block(a,b,h-.42,h-.18,.32,CORNICE)
                self.block(a,b,h-.72,h-.58,.15,STONE,shade=.78)
                for k in range(round(length/.84)):
                    p = a+(k+.5)*u*length/round(length/.84)
                    self.block(p-v*.06,p+v*.42,h-.58,h-.25,.23,OAK)
            if length < 2.2:
                continue
            n = max(1,round(length/3.25))
            for j in range(n):
                p = a+(b-a)*(j+.5)/n
                for level,y in enumerate(floors):
                    if level==0 and (j%2 or (a is pts[-1] and abs((j+.5)/n-.5)*length<1.8)):
                        continue
                    self.slit(p,u,v,y,.52 if level==len(floors)-1 else .25)
        self.roof(pts,h,rise)

    def buttress(self,x,z,r,h):
        count = 10 if self.detail else 6
        ring = [np.array([cos(i*2*pi/count),sin(i*2*pi/count)])*r for i in range(count)]
        for a,b in pairs(ring):
            c = np.array([x,z])
            self.face([at(c+a*1.25,-.5),at(c+b*1.25,-.5),at(c+b*.77,h),at(c+a*.77,h)],
                      STONE,at(a+b,0),True)
        self.face([at(p*.77+[x,z],h) for p in ring],CORNICE,[0,1,0],True)

    def doorway(self,a,b,base):
        # Closed tower doors facing the yards, with split oak planks and strap hinges.
        u,v = axis(a,b)
        center = (np.array(a)+b)*.5
        def pos(x,z):
            return center+x*u+z*v
        def beam(lo,hi,z,y,h,w,color,shade=1):
            self.block(pos(lo,z),pos(hi,z),base+y,base+y+h,w,color,shade=shade)
        beam(-1,1,.035,-.025,2.62,.09,DARK)
        for j in range(10):
            left = -.93+j*.186
            beam(left,left+.178,.106,0,2.51,.055,OAK,self.rng.uniform(.64,1))
        for d in [-1,1]:
            for i in range(7):
                beam(d*.98,d*1.36,.105,.38*i,.367,.26,CORNICE,self.rng.uniform(.79,1.02))
            for y in [.42,1.72,2.22]:
                beam(d*.99,d*.16,.15,y,.105,.044,IRON)
            beam(d*.09,d*.25,.17,1,.29,.055,IRON)
            beam(d*.12,d*.22,.21,1.1,.1,.058,CORNICE)
            beam(d*1.03,d*1.24,.44,3.13,.19,1.05,OAK)
        beam(-1.51,1.51,.11,2.63,.35,.32,CORNICE)
        beam(-1.75,1.75,.92,3.23,.16,.17,OAK)
        for x in np.linspace(-1.64,1.64,15):
            self.face([at(pos(x-.12,-.03),base+3.8),at(pos(x+.12,-.03),base+3.8),
                       at(pos(x+.12,1.05),base+3.34),at(pos(x-.12,1.05),base+3.34)],
                      TILE,[0,1,0],shade=self.rng.uniform(.8,1.08))

    def gallery(self):
        # Timber lookout above the inner arch. Short struts tie it to the wall.
        self.block((-3.6,12.34),(3.6,12.34),8.35,8.52,1.23,OAK)
        for x in np.linspace(-3.35,3.35,7):
            self.block((x,11.68),(x,13.1),8.1,8.38,.24,OAK)
            self.block((x-.08,12.84),(x+.08,12.84),8.48,10.4,.17,OAK)
            for d in [-.075,.075]:
                self.face([(x+d,7.03,11.73),
                           (x+d,8.13,12.92),(x+d,8.13,12.65),(x+d,7.3,11.73)],OAK,[d,0,0])
        self.block((-3.53,12.83),(3.53,12.83),9.47,9.59,.19,OAK)
        for x in np.linspace(-3.43,3.43,38):
            self.block((x-.078,12.77),(x+.078,12.77),8.5,9.39,.11,OAK,shade=self.rng.uniform(.68,1))
        for x in np.linspace(-3.75,3.75,28):
            self.face([(x-.139,10.89,11.57),(x+.139,10.89,11.57),(x+.139,10.32,13.2),
                       (x-.139,10.32,13.2)],TILE,[0,1,0],shade=self.rng.uniform(.84,1.16))
        self.block((-3.88,13.15),(3.88,13.15),10.17,10.33,.16,OAK)

    def build(self):
        self.floor(COURT,(1,1))
        self.floor(BAILEY,(3,18))
        self.face([(-2.1,.07,26),(2.1,.07,26),(2.1,-.02,28),(-2.1,-.02,28)],
                  (.85,.8,.71),[0,1,0],True)
        self.wall(WEST_WALL,10.3,2)
        self.wall(RIVER_WALL,8.75,1.67)
        self.wall(SOUTH_WALL,9.15,2.15,2)
        self.wall(OUTER_WALL,5.52,1.5,2)
        self.tower(KEEP,15.55,[5.0,8.1,11.1,14.0],2.58)
        self.tower(NORTH,14.15,[5.1,8.65,12.36],2.33)
        self.tower(LOWER,8.45,[3.65,6.85],1.42)
        self.prism(EAST,-1,8.94,solid=True)
        for i,(a,b) in enumerate(pairs(EAST)):
            a,b = np.array(a),np.array(b)
            if i in (0,1,2,5):
                self.block(a,b,8.89,9.88 if i==0 else 9.53,1.05)
            if self.detail:
                for j in range(5):
                    p = a+(b-a)*j/5
                    self.block(p,p+(b-a)*.19,9.5 if i in (0,1,2,5) else 8.9,
                               self.rng.uniform(9.85,10.51) if i in (0,1,2,5) else self.rng.uniform(9.04,9.6),.96)
        for column in [(-13.5,-.95,1.48,11.6),(-2.85,-5.3,1.29,10.6),(3.9,-20,1.4,12),
                       (9,-5.1,1.23,8.6),(13.94,1.28,1.1,8.1),(-12.54,18.18,1.1,5.8),
                       (-3.5,26.5,1.12,6.4),(3.5,26.5,1.12,6.4)]:
            self.buttress(*column)
        if self.detail:
            self.gallery()
            self.doorway(KEEP[-1],KEEP[0],3.07)
            self.doorway(NORTH[-1],NORTH[0],3.07)
            self.doorway(LOWER[0],(20.3,24.003),.07)
            for seq,h,w in [(RIVER_WALL,7.4,1.67),(WEST_WALL,9,2),(OUTER_WALL,4.05,1.5)]:
                for a,b in zip(seq,seq[1:]):
                    u,v = axis(a,b)
                    if seq is OUTER_WALL:
                        v = -v
                    if np.linalg.norm(np.subtract(a,b))<7:
                        continue
                    for t in (.28,.68):
                        self.slit(np.array(a)*(1-t)+np.array(b)*t+v*w/2,u,v,h,.24,.82)
        return self


def write_assets():
    doc = dict(asset=dict(version='2.0',generator='The Mountain Remembers / Beltistsikhe',
                          copyright='Adapted from Bebristsikhe by bumbeishvili, CC BY 4.0'),
               nodes=[], meshes=[], scene=0, scenes=[dict(nodes=[0,1])], buffers=[],bufferViews=[],accessors=[])
    buf = bytearray()

    def pack(data,kind):
        while len(buf)%4:
            buf.append(0)
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=data.nbytes))
        buf.extend(data.tobytes())
        acc = dict(bufferView=len(doc['bufferViews'])-1,count=len(data),type=kind,
                   componentType=5123 if kind=='SCALAR' else 5126)
        if kind=='VEC3':
            acc.update(min=data.min(axis=0).tolist(),max=data.max(axis=0).tolist())
        doc['accessors'].append(acc)
        return len(doc['accessors'])-1

    for index,name in enumerate(['Citadel','Skyline']):
        model = Model(index==0).build()
        arr = np.array(model.verts,dtype='<f4')
        assert len(arr)<65536 and np.isfinite(arr).all()
        attrs = dict(POSITION=pack(arr[:,:3],'VEC3'),NORMAL=pack(arr[:,3:6],'VEC3'),
                     TEXCOORD_0=pack(arr[:,6:8],'VEC2'),COLOR_0=pack(arr[:,8:],'VEC4'))
        indices = pack(np.array(model.indices,dtype='<u2'),'SCALAR')
        doc['meshes'].append(dict(name=name,primitives=[dict(attributes=attrs,indices=indices)]))
        doc['nodes'].append(dict(mesh=index,name=name))
        print(name,len(model.indices)//3,'triangles',arr[:,:3].min(0),arr[:,:3].max(0))
    doc['buffers'].append(dict(uri='beltistsikhe.bin',byteLength=len(buf)))
    (OUT/'beltistsikhe.gltf').write_text(json.dumps(doc,indent=2)+'\n')
    (OUT/'beltistsikhe.bin').write_bytes(buf)
    faces = ', '.join(str(round(float(f),4)) for p in model.solids for f in p)
    print(len(model.solids)//3, 'collision triangles')
    (OUT/'shell.tres').write_text('[gd_resource type="ConcavePolygonShape3D" format=3]\n\n'
                                   '[resource]\nbackface_collision = true\ndata = PackedVector3Array('+faces+')\n')


if __name__=='__main__':
    write_assets()
    masonry()

"""Offline Living Fresco re-projection for the existing historical cathedral UVs.
Usage: python style_svetitskhoveli.py SOURCE_GLB OUTPUT_DIR
Requires numpy, scipy, opencv-python, Pillow, numba. No Godot runtime code.
The historical_lods.bin/glTF geometry is intentionally not rewritten.
"""
import argparse, hashlib, io, json, struct, zipfile
from pathlib import Path
import numpy as np
import cv2
from PIL import Image
from scipy.spatial.transform import Rotation
from scipy.ndimage import distance_transform_edt
from numba import njit

SIZE=2464
SOURCE_SHA='ce8b34d974988b62b3dad61d48d1218c02d685d06c803579a74effa4dd06698e'
# Fitted to every vertex of the checked-in historical near LOD; residual < 5e-8 UV.
# name, screen axes, depth axis/sign, U affine, V affine, normalized slot rectangle
VIEWS=[
 ('south',0,1,2,1,.007035996847560915,.18784735971871788,-.00703365384515706,.36277043252542696,(0,0,.465,.374)),
 ('north',0,1,2,-1,-.007033420138898953,.7671336163825024,-.007033653853137361,.36277043300175305,(.5,0,.965,.374)),
 ('east',2,1,0,1,-.007040509247946918,.11224681709113357,-.007044491523799357,.738326392082934,(0,.376,.242,.75)),
 ('west',2,1,0,-1,.007043046104676925,.3725767232913204,-.0070444915107601876,.7383263914031488,(.25,.376,.49,.75)),
 ('top',0,2,1,1,.007958170585777224,.7063980106627945,.007954671578576225,.5099614330752649,(.5,.376,1,.645)),
]
# Exact 52 unique vertices and 83 triangles of the existing eastern repair.
REPAIR_V=np.array([[22,12.5,12.4],[22,1,12.4],[22,1,-12.6],[22,13.6,13],[22,17.5,4.6],[22,20,4.6],[22,22.5,6],[22,22.5,-6.2],[22,27.5,-0.1],[22,20,-4.3],[22,17.5,-4.3],[22,12.5,-12.6],[22,13.6,-13.3],[22,1,-12.1],[22,8,-12.1],[29,8,-12.1],[29,1,-12.1],[22,9,-12.9],[29,9,-12.9],[22,11.5,-3.6],[29,11.5,-3.6],[22,14.2,-3.6],[29,14.2,-3.6],[22,15,-4.5],[29,15,-4.5],[22,17.1,.6],[29,17.1,.6],[22,15,5.4],[29,15,5.4],[22,14.2,4.4],[29,14.2,4.4],[22,11.5,4.4],[29,11.5,4.4],[22,9,13.3],[29,9,13.3],[22,8,12.4],[29,8,12.4],[29,1,12.4],[29,1,-4.9],[29,7.2,-4.9],[35.5,7.2,-4.9],[35.5,1,-4.9],[29,7.5,-5.4],[35.5,7.5,-5.4],[29,10.6,.8],[35.5,10.6,.8],[29,7.4,6],[35.5,7.4,6],[29,6.8,5.3],[35.5,6.8,5.3],[29,1,5.3],[35.5,1,5.3]],np.float32)
REPAIR_F=np.array([[0,1,2],[3,0,2],[4,3,2],[5,4,2],[6,5,2],[7,8,6],[9,7,6],[10,9,6],[10,6,2],[11,12,10],[2,11,10],[13,14,15],[13,15,16],[14,17,18],[14,18,15],[17,19,20],[17,20,18],[19,21,22],[19,22,20],[21,23,24],[21,24,22],[23,25,26],[23,26,24],[25,27,28],[25,28,26],[27,29,30],[27,30,28],[29,31,32],[29,32,30],[31,33,34],[31,34,32],[33,35,36],[33,36,34],[35,1,37],[35,37,36],[1,13,16],[1,16,37],[13,1,35],[36,37,16],[13,35,33],[34,36,16],[13,33,31],[32,34,16],[13,31,29],[30,32,16],[29,27,25],[26,28,30],[29,25,23],[24,26,30],[29,23,21],[22,24,30],[29,21,19],[20,22,30],[13,29,19],[20,30,16],[19,17,14],[15,18,20],[19,14,13],[16,15,20],[38,39,40],[38,40,41],[39,42,43],[39,43,40],[42,44,45],[42,45,43],[44,46,47],[44,47,45],[46,48,49],[46,49,47],[48,50,51],[48,51,49],[50,38,41],[50,41,51],[38,50,48],[49,51,41],[38,48,46],[47,49,41],[38,46,44],[45,47,41],[44,42,39],[40,43,45],[44,39,38],[41,40,45]],np.int32)

def load_source(path):
    raw=Path(path).read_bytes(); sha=hashlib.sha256(raw).hexdigest()
    if sha!=SOURCE_SHA: raise ValueError('Unexpected source revision: '+sha)
    n,k=struct.unpack_from('<II',raw,12);j=json.loads(raw[20:20+n]); bstart=20+n+8
    def acc(i):
        a=j['accessors'][i];b=j['bufferViews'][a['bufferView']];dt={5126:'<f4',5125:'<u4'}[a['componentType']];c={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]
        return np.frombuffer(raw,dt,count=a['count']*c,offset=bstart+b['byteOffset']+a.get('byteOffset',0)).reshape(-1,c)
    v=acc(0); uv=acc(2).copy();faces=acc(1).reshape(-1,3).astype(np.int32)
    bl=v[:,[0,2,1]].copy();bl[:,1]*=-1
    q=[.8407676815986633,.3856739401817322,.1519278585910797,-.3482573926448822]
    bl=Rotation.from_quat([*q[1:],q[0]]).apply(bl)
    bl=(bl-np.array([3.925037145614624,2.5800395011901855,1.8742796182632446]))*18.27958106994629
    g=bl[:,[0,2,1]].copy();g[:,2]*=-1
    im=j['bufferViews'][j['images'][0]['bufferView']]; tex=np.asarray(Image.open(io.BytesIO(raw[bstart+im['byteOffset']:bstart+im['byteOffset']+im['byteLength']])).convert('RGB'))
    return g.astype(np.float32),uv,faces,tex

def crop(p,uv,f):
    # Only the church, with the same eastern cut as the historical game mesh.
    keep=(p[:,0]>=-25.6)&(p[:,0]<22.0)&(p[:,2]>=-16.2)&(p[:,2]<=16.2)&(p[:,1]>=.56)
    f=f[keep[f].all(1)]
    used, inv=np.unique(f,return_inverse=True)
    return p[used],uv[used],inv.reshape(-1,3).astype(np.int32)

def face_norm(p,f):
    n=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
    return n/np.maximum(1e-8,np.linalg.norm(n,axis=1,keepdims=True))

@njit(cache=True)
def raster(points, uv, tri, tex, w, h):
    depth=np.full((h,w),-1e10,np.float32); out=np.zeros((h,w,3),np.uint8); owner=np.full((h,w),-1,np.int32)
    for fi in range(len(tri)):
        a,b,c=tri[fi];x0,y0,z0=points[a];x1,y1,z1=points[b];x2,y2,z2=points[c]
        den=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(den)<1e-8:continue
        xmin=max(0,int(np.floor(min(x0,x1,x2))));xmax=min(w-1,int(np.ceil(max(x0,x1,x2))))
        ymin=max(0,int(np.floor(min(y0,y1,y2))));ymax=min(h-1,int(np.ceil(max(y0,y1,y2))))
        for y in range(ymin,ymax+1):
            for x in range(xmin,xmax+1):
                l0=((y1-y2)*(x+.5-x2)+(x2-x1)*(y+.5-y2))/den;l1=((y2-y0)*(x+.5-x2)+(x0-x2)*(y+.5-y2))/den;l2=1-l0-l1
                if min(l0,l1,l2)<-1e-6:continue
                d=l0*z0+l1*z1+l2*z2
                if d<=depth[y,x]:continue
                depth[y,x]=d;owner[y,x]=fi
                u=l0*uv[a,0]+l1*uv[b,0]+l2*uv[c,0];v=l0*uv[a,1]+l1*uv[b,1]+l2*uv[c,1]
                U=min(tex.shape[1]-1,max(0.,u*(tex.shape[1]-1)));V=min(tex.shape[0]-1,max(0.,v*(tex.shape[0]-1)))
                i=int(U);j=int(V);ii=min(i+1,tex.shape[1]-1);jj=min(j+1,tex.shape[0]-1);du=U-i;dv=V-j
                for ch in range(3):out[y,x,ch]=int((1-du)*(1-dv)*tex[j,i,ch]+du*(1-dv)*tex[j,ii,ch]+(1-du)*dv*tex[jj,i,ch]+du*dv*tex[jj,ii,ch]+.5)
    return out,depth,owner

def smoothstep(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def rgb(s):return np.array([int(s[i:i+2],16) for i in (0,2,4)],np.float32)
def ramp(luma,colors):
    a=np.array([rgb(c) for c in colors]);stops=[0,17,45,82,130,181,225,255]
    return np.stack([np.interp(luma,stops,a[:,i]) for i in range(3)],axis=-1).astype(np.float32)
def grade(src,roof):
    r,g,b=np.moveaxis(src,-1,0);luma=.2126*r+.7152*g+.0722*b
    # Reduce blue photo shadows, preserve dark openings and the stone relief.
    red=smoothstep(5,26,(r-g)-.35*(g-b));leaf=smoothstep(2,20,g-r)*smoothstep(1,20,g-b)
    clay=np.maximum(red*.49,roof*.87)*smoothstep(14,52,luma);moss=leaf*(1-clay)*.64
    stone=ramp(luma,['211A15','403124','77644C','A88F6D','CDB28C','E3CAA1','F0DDB9','F7EAD1'])
    tile=ramp(luma,['271F1A','453126','6D4B38','925C41','AF7655','CA956D','DFB78A','EFCEA4'])
    olive=ramp(luma,['28261C','483D29','706340','91824F','AEA06A','CCC08B','E1D6AF','EDE3C9'])
    p=stone*(1-clay[...,None])+tile*clay[...,None];p=p*(1-moss[...,None])+olive*moss[...,None]
    warm=luma[...,None]+(src-luma[...,None])*.42
    return np.clip(.95*p+.05*warm,0,255)
def hash2(a,b):
    return np.mod(np.sin(a*127.1+b*311.7)*43758.5453,1.)
def stone_pattern(a,b,scale=1.,base=(190,163,123)):
    # Staggered ashlar, soft mortar, subtle broad irregular pigment variation.
    a=a/scale;b=b/scale
    row=np.floor(b/.48); by=b/.48-row
    xx=a/.94+np.mod(row,2)*.5+(hash2(row,row+7)-.5)*.2
    col=np.floor(xx); bx=xx-col
    edge=np.minimum(np.minimum(bx,1-bx)*.94,np.minimum(by,1-by)*.48)
    seam=1-smoothstep(.014,.047,edge)
    broad=3*np.sin(a*1.6+b*.6)+2*np.sin(a*4.2-b*3.6)+2*np.sin(a*17.1+b*13.7)
    delta=(hash2(row,col)-.5)*21+broad
    stone=np.array(base,np.float32)+delta[...,None]*np.array([1,.86,.64],np.float32)
    mortar=np.array([126,106,80],np.float32)+broad[...,None]*.5
    return stone*(1-seam[...,None]*.66)+mortar*(seam[...,None]*.66)
def roof_pattern(a,b):
    wave=.5+.5*np.cos(a*2*np.pi/.24);row=np.floor(b/.58);along=b/.58-row
    seam=1-smoothstep(.015,.065,np.minimum(along,1-along)*.58)
    var=(hash2(np.floor(a/.24),row)-.5)*17+wave*15-seam*13
    return np.array([171,115,78],np.float32)+var[...,None]*np.array([1,.8,.65])
def arch(a,b,center,bottom,width,top):
    radius=width*.5; spring=top-radius
    return (np.abs(a-center)<radius)&(b>=bottom)&((b<=spring)|((a-center)**2+(b-spring)**2<=radius**2))
def pad_nearest(img,mask):
    if not np.any(mask):return img
    _,idx=distance_transform_edt(~mask,return_indices=True)
    return img[idx[0],idx[1]]
def project(pos, spec, size, box):
    _,a,b,d,sign,us,uo,vs,vo,_=spec;x0,y0,_,_=box
    return np.stack([(pos[:,a]*us+uo)*size-x0,(pos[:,b]*vs+vo)*size-y0,pos[:,d]*sign],1).astype(np.float32)
def render_atlas(p,uv,f,tex,size=SIZE):
    out=np.zeros((size,size,3),np.uint8);out[:]=[153,130,99]
    n=face_norm(p,f);rn=face_norm(REPAIR_V,REPAIR_F); white=np.full((1,1,3),255,np.uint8);ruv=np.zeros((len(REPAIR_V),2),np.float32)
    report=[]
    for spec in VIEWS:
        name,a,b,d,sign,us,uo,vs,vo,rect=spec;box=tuple(int(round(v*size)) for v in rect);x0,y0,x1,y1=box; w=x1-x0;h=y1-y0
        pp=project(p,spec,size,box);im,dep,own=raster(pp,uv,f,tex,w,h)
        rp=project(REPAIR_V,spec,size,box);_,rd,ro=raster(rp,ruv,REPAIR_F,white,w,h)
        mask=own>=0; repaired=(ro>=0)&((~mask)|(rd>=dep-.025));allmask=mask|repaired
        # A nearest-filled image avoids filtering black across silhouette gaps.
        orig=pad_nearest(im,mask)
        yy,xx=np.mgrid[:h,:w].astype(np.float32);world=np.zeros((h,w,3),np.float32)
        world[:,:,a]=((xx+x0+.5)/size-uo)/us;world[:,:,b]=((yy+y0+.5)/size-vo)/vs;world[:,:,d]=np.where(repaired,rd,dep)*sign
        yn=n[np.maximum(own,0),1]; roof=smoothstep(.27,.73,np.maximum(0,yn))*smoothstep(4.7,9.0,world[:,:,1]);roof=np.where(mask,roof,0).astype(np.float32)
        roof=pad_nearest(roof,mask);roof=cv2.GaussianBlur(roof,(0,0),1.15)
        # Higher native projection resolution and modest filtering; no artificial upscaling.
        med=cv2.bilateralFilter(orig,7,17,2.0); broad=cv2.GaussianBlur(med,(0,0),1.8)
        src=.66*med.astype(np.float32)+.14*broad.astype(np.float32)+.20*orig.astype(np.float32)
        styled=grade(src,roof)
        if repaired.any():
            q=world.copy(); q[~repaired]=0
            nry=np.abs(rn[np.maximum(ro,0),1]);isroof=(nry>.20)&(q[:,:,1]>6.65)
            # Vertical faces use world-space stone courses, roof planes use clay tile rows.
            u=q[:,:,2] if name in ('east','west') else q[:,:,0]
            masonry=stone_pattern(u,q[:,:,1],base=(190,164,125))
            if name=='top':masonry=stone_pattern(q[:,:,0],q[:,:,2],base=(195,170,130))
            tile=roof_pattern(q[:,:,0] if name in ('north','south','top') else q[:,:,2],q[:,:,2] if name in ('north','south','top') else q[:,:,0])
            surf=np.where(isroof[...,None],tile,masonry)
            if name=='east':
                z=q[:,:,2];y=q[:,:,1];x=q[:,:,0]
                # The earlier simplified gable repair has painted recesses rather
                # than new modeled window holes. Keep them restrained and aligned.
                cut=((np.abs(x-22)<.18)&arch(z,y,-.12,19.4,1.42,24.0))|((np.abs(x-29)<.18)&arch(z,y,.65,10.4,1.45,14.4))
                cut|=((np.abs(x-29)<.18)&(arch(z,y,-8.2,3.7,1.16,7.0)|arch(z,y,8.6,3.7,1.16,7.0)))
                cut|=((np.abs(x-35.5)<.18)&arch(z,y,.2,1.0,2.12,5.6))
                cut|=((np.abs(x-35.5)<.18)&(arch(z,y,-3.1,3.4,.68,5.3)|arch(z,y,3.4,3.4,.68,5.3)))
                surf[cut]=[53,40,29]
            styled[repaired]=surf[repaired]
        styled=pad_nearest(styled,allmask)
        out[y0:y1,x0:x1]=np.rint(np.clip(styled,0,255)).astype(np.uint8)
        report.append({'projection':name,'source_pixels':int((mask&~repaired).sum()),'repair_pixels':int(repaired.sum()),'slot':list(box)})
        print(name,'pixels',report[-1],flush=True)
    return out,report

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('source',type=Path);parser.add_argument('out',type=Path);args=parser.parse_args();args.out.mkdir(parents=True,exist_ok=True)
    p,uv,f,tex=load_source(args.source);p,uv,f=crop(p,uv,f)
    print('Source crop',len(p),len(f),flush=True)
    image,report=render_atlas(p,uv,f,tex)
    Image.fromarray(image).save(args.out/'living_fresco.webp',quality=94,method=6)
    Image.fromarray(image).resize((1232,1232),Image.Resampling.LANCZOS).save(args.out/'atlas_preview.png')
    result={'style':'The Living Fresco - Golden Kartli','source_glb_sha256':SOURCE_SHA,'source_atlas':[4096,4096],'previous_atlas':[2048,2048],'atlas':[SIZE,SIZE],'linear_resolution_increase_percent':(SIZE/2048-1)*100,'texel_count_increase_percent':((SIZE/2048)**2-1)*100,'atlas_bytes':(args.out/'living_fresco.webp').stat().st_size,'source_crop_triangles':len(f),'existing_repair_triangles':len(REPAIR_F),'projections':report,'existing_mesh_blob':'9b48773ed231acd36f11a8e7080828e38ff28142','method':'Native re-projection from the 4096 px scan into the existing historical UV slots; reconstructed repair projections; restrained warm palette and edge-preserving filtering. Geometry, normals, UVs and indices remain unchanged.'}
    (args.out/'fresco_report.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
if __name__=='__main__':main()

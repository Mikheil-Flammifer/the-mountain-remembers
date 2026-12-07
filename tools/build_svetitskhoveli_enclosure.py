"""Build the scan-footprint, period-inspired Svetitskhoveli enclosure offline.
Usage: python build_svetitskhoveli_enclosure.py OUTPUT_DIR
The modern 1787 fortification/towers and modern compounds are NOT recreated.
The wall centerline is traced from the calibrated author-supplied scan; its
height, section and gate placement are authored approximations for the game.
"""
import argparse, base64, json, math
from pathlib import Path
import numpy as np
import cv2
from PIL import Image

# Cathedral-local metres, from the scan's top projection. No town/ground scan.
FOOTPRINT=np.array([[-50.,-44.],[65.,-40.],[64.,74.],[14.,78.],[-59.,65.],[-55.,6.]],np.float64)
WALL_H=4.35
WALL_T=1.3
GATE_EDGE=3
GATE_X=6.
GATE_WIDTH=6.8
PORTAL_WIDTH=10.2
GATE_SPRING=3.3
GATE_RADIUS=GATE_WIDTH/2
PORTAL_H=7.55
WORLD_Z=-104.

def fmt(x):
    if abs(x)<.0000005:x=0.
    return f'{x:.6f}'.rstrip('0').rstrip('.') if x else '0'
def vec(x):return 'Vector3('+', '.join(fmt(float(a)) for a in x)+')'
def norm(a):return a/np.linalg.norm(a)
def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)

class Mesh:
    def __init__(self): self.p=[];self.n=[];self.uv=[];self.idx=[]
    def poly(self,pts,uv,desired=None):
        p=np.asarray(pts,float);u=np.asarray(uv,float)
        n=norm(np.cross(p[1]-p[0],p[2]-p[0]))
        if desired is not None and np.dot(n,desired)<0:p=p[::-1];u=u[::-1];n=-n
        off=len(self.p); self.p.extend(p);self.n.extend([n]*len(p));self.uv.extend(u)
        for j in range(1,len(p)-1):self.idx.extend([off,off+j,off+j+1])
    def face(self,pts,desired,axis=None,scale=4.):
        p=np.asarray(pts,float);n=np.asarray(desired,float)
        if axis is None:
            if abs(n[1])>.8:uv=p[:,[0,2]]/scale
            else:
                a=np.array([n[2],0,-n[0]]);a=norm(a);uv=np.stack([p@a,-p[:,1]],1)/scale
        else:uv=np.stack([p@axis,-p[:,1]],1)/scale
        self.poly(p,uv,n)
    def arrays(self):return np.array(self.p,np.float32),np.array(self.n,np.float32),np.array(self.uv,np.float32),np.array(self.idx,np.uint16).reshape(-1,3)

def xyz(p,y):return np.array([p[0],y,p[1]],float)
def right(v):return np.array([v[1],-v[0]])
def line_miter(points, half):
    out=[];inn=[]
    for i,p in enumerate(points):
        a=norm(p-points[i-1]);b=norm(points[(i+1)%len(points)]-p)
        na=right(a);nb=right(b);m=norm(na+nb);d=half/max(.1,np.dot(m,nb));out.append(p+m*d);inn.append(p-m*d)
    return np.array(out),np.array(inn)

def band(mesh,a,b,c,d,y0,y1,side):
    # a,b = two endpoints on outward face, c,d = two endpoints inward.
    direction=norm(b-a);side3=xyz(side,0);axis=xyz(direction,0)
    mesh.face([xyz(a,y0),xyz(b,y0),xyz(b,y1),xyz(a,y1)],side3,axis)
    mesh.face([xyz(d,y0),xyz(c,y0),xyz(c,y1),xyz(d,y1)],-side3,axis)
    mesh.face([xyz(a,y1),xyz(b,y1),xyz(d,y1),xyz(c,y1)],[0,1,0])
    mesh.face([xyz(a,y0),xyz(c,y0),xyz(d,y0),xyz(b,y0)],[0,-1,0])
    # End caps hidden at joins, needed at the gate transition.
    mesh.face([xyz(c,y0),xyz(a,y0),xyz(a,y1),xyz(c,y1)],-axis)
    mesh.face([xyz(b,y0),xyz(d,y0),xyz(d,y1),xyz(b,y1)],axis)

def box(mesh,center,axis,normal,half_w,half_t,bottom,top):
    a=center-axis*half_w+normal*half_t;b=center+axis*half_w+normal*half_t
    c=center-axis*half_w-normal*half_t;d=center+axis*half_w-normal*half_t
    band(mesh,a,b,c,d,bottom,top,normal)

def build_mesh():
    m=Mesh();segments=[];o,i=line_miter(FOOTPRINT,WALL_T/2)
    po,pi=line_miter(FOOTPRINT,.82);co,ci=line_miter(FOOTPRINT,.78)
    # The scan has a sloping/bent wall line. Gate is placed on the same
    # south boundary in the playable approach, preserving the existing course.
    ga=FOOTPRINT[GATE_EDGE];gb=FOOTPRINT[(GATE_EDGE+1)%len(FOOTPRINT)]
    gd=norm(gb-ga);gn=right(gd);gc=ga+(gb-ga)*((GATE_X-ga[0])/(gb[0]-ga[0]))
    left=gc-gd*PORTAL_WIDTH/2;rightp=gc+gd*PORTAL_WIDTH/2
    for j,a in enumerate(FOOTPRINT):
        k=(j+1)%len(FOOTPRINT);b=FOOTPRINT[k];direction=norm(b-a);normal=right(direction)
        chunks=[(a,b,0,1)]
        if j==GATE_EDGE:chunks=[(a,left,0,None),(rightp,b,None,1)]
        for aa,bb,at,bt in chunks:
            def edge(outer,inner,half):
                ao=outer[j] if at==0 else aa+normal*half;ai=inner[j] if at==0 else aa-normal*half
                bo=outer[k] if bt==1 else bb+normal*half;bi=inner[k] if bt==1 else bb-normal*half
                return ao,bo,ai,bi
            band(m,*edge(o,i,.65),0,WALL_H-.25,normal)
            band(m,*edge(po,pi,.82),0,.28,normal)
            band(m,*edge(co,ci,.78),WALL_H-.25,WALL_H,normal)
            segments.append((aa.tolist(),bb.tolist(),WALL_T,WALL_H))
    # Plain, thick medieval-inspired gateway. No later towers, crenellations,
    # belfry, modern roofs or scanned surrounding construction.
    t=1.02;r=GATE_RADIUS;spring=GATE_SPRING;outer=PORTAL_WIDTH/2
    box(m,gc-gd*(outer+r)/2,gd,gn,(outer-r)/2,t,0,PORTAL_H)
    box(m,gc+gd*(outer+r)/2,gd,gn,(outer-r)/2,t,0,PORTAL_H)
    # Arch bridge is a series of extruded four-corner voussoirs. The arch
    # aperture extends from y=0 to 6.7 m and is genuinely open geometry.
    # Fill the spandrel with stone courses; the narrow rim uses separate depth.
    def gp(u,y,depth):return xyz(gc+gd*u+gn*depth,y)
    arch_count=16
    for j in range(arch_count):
        q0=math.pi*j/arch_count;q1=math.pi*(j+1)/arch_count
        u0=r*math.cos(q0);u1=r*math.cos(q1);y0=spring+r*math.sin(q0);y1=spring+r*math.sin(q1)
        # Panel from arch soffit up to the flat stone cornice.
        m.face([gp(u0,y0,t),gp(u1,y1,t),gp(u1,PORTAL_H,t),gp(u0,PORTAL_H,t)],xyz(gn,0),xyz(gd,0))
        m.face([gp(u0,y0,-t),gp(u0,PORTAL_H,-t),gp(u1,PORTAL_H,-t),gp(u1,y1,-t)],xyz(-gn,0),xyz(gd,0))
        m.face([gp(u0,y0,-t),gp(u0,y0,t),gp(u1,y1,t),gp(u1,y1,-t)],[-gd[0]*math.cos((q0+q1)/2),-math.sin((q0+q1)/2),-gd[1]*math.cos((q0+q1)/2)])
        # Slightly projecting arch rim to make the entrance readable.
        rr=r+.36;ou0=rr*math.cos(q0);ou1=rr*math.cos(q1);oy0=spring+rr*math.sin(q0);oy1=spring+rr*math.sin(q1)
        for s in (-1,1):
            dep=s*(t+.14)
            m.face([gp(u0,y0,dep),gp(u1,y1,dep),gp(ou1,oy1,dep),gp(ou0,oy0,dep)],xyz(gn*s,0),xyz(gd,0))
            m.face([gp(u0,y0,s*t),gp(u1,y1,s*t),gp(u1,y1,dep),gp(u0,y0,dep)],[-gd[0]*math.cos((q0+q1)/2),-math.sin((q0+q1)/2),-gd[1]*math.cos((q0+q1)/2)])
    # Plain stepped coping, rather than the eighteenth-century battlements.
    box(m,gc,gd,gn,outer+.17,t+.13,PORTAL_H-.02,PORTAL_H+.26)
    # Corner and gate plinth buttresses, deliberately low and plain.
    for j,c in enumerate(FOOTPRINT):
        v=norm(FOOTPRINT[(j+1)%len(FOOTPRINT)]-FOOTPRINT[j-1]);nn=right(v)
        box(m,c,v,nn,.84,.9,0,1.0)
    for s in (-1,1):
        c=gc+gd*s*(outer-.38);box(m,c,gd,gn,.65,t+.18,0,.36)
    p,n,uv,f=m.arrays()
    return m,segments,gc,gd,gn

def make_texture(size=1024):
    # Seamless 4 m rubble/ashlar masonry, aged earth pigments, broad brush-like
    # variation. The layout deliberately avoids machine-regular brick courses.
    rng=np.random.default_rng(20261207);y,x=np.mgrid[:size,:size].astype(np.float32);x=(x+.5)/size*4;y=(y+.5)/size*4
    xx=np.mod(x+.025*np.sin(2*np.pi*y/4*5)+.015*np.sin(2*np.pi*(x+y)/4*7),4)
    yy=np.mod(y+.017*np.sin(2*np.pi*x/4*7)+.011*np.sin(2*np.pi*(x-y)/4*9),4)
    heights=np.array([.39,.56,.44,.51,.38,.61,.48,.63]);heights*=4/heights.sum();edges=np.r_[0,np.cumsum(heights)]
    rgb=np.zeros((size,size,3),np.float32);base=np.array([193.,168.,129.],np.float32)
    noise=2.1*np.sin(2*np.pi*(x+2*y)/4)+2.4*np.sin(2*np.pi*(3*x-y)/4)+1.2*np.sin(2*np.pi*(11*x+7*y)/4)
    for row in range(len(heights)):
        use=(yy>=edges[row])&(yy<edges[row+1]);shift=(row*.68+rng.uniform(-.2,.2))%4
        a=np.mod(xx+shift,4);num=int(rng.integers(5,8));width=rng.uniform(.48,1.05,num);width*=4/width.sum();xe=np.r_[0,np.cumsum(width)]
        for col in range(num):
            mask=use&(a>=xe[col])&(a<xe[col+1]);lo=a-xe[col];hi=xe[col+1]-a;up=yy-edges[row];down=edges[row+1]-yy
            dist=np.minimum(np.minimum(lo,hi),np.minimum(up,down));seam=1-smooth(.009,.035,dist)
            color=base+rng.uniform(-22,19)*np.array([1.,.84,.64])+rng.uniform(-6,6)*np.array([1.,.25,-.55]);broad=noise+3*np.sin(2*np.pi*(x*2+y)/4+row*.7+col)
            body=color[None,None,:]+broad[...,None]*np.array([1.,.85,.67]);mortar=np.array([145.,125.,95.])+noise[...,None]*.8
            val=body*(1-.72*seam[...,None])+mortar*.72*seam[...,None]
            # A softly lit upper edge and darker bottom edge; no harsh outlines.
            val+=((smooth(.02,.055,up)-smooth(.055,.13,up))*7-(smooth(.014,.04,down)-smooth(.04,.09,down))*8)[...,None]
            rgb[mask]=val[mask]
    return np.rint(np.clip(rgb,0,255)).astype(np.uint8)

def export_obj(m,path):
    # OBJ is imported as a Mesh resource by Godot, so the scene can assign
    # its single opaque material directly rather than depend on glTF node names.
    p,n,uv,f=m.arrays()
    with path.open('w',encoding='utf-8',newline='\n') as out:
        out.write('# The Mountain Remembers / Living Fresco enclosure\no Enclosure\n')
        for v in p:out.write('v '+' '.join(fmt(float(x)) for x in v)+'\n')
        for u,v in uv:out.write('vt '+fmt(float(u))+' '+fmt(float(1-v))+'\n')
        for v in n:out.write('vn '+' '.join(fmt(float(x)) for x in v)+'\n')
        for face in f:
            out.write('f '+' '.join(f'{i+1}/{i+1}/{i+1}' for i in face)+'\n')

def tscn(segments,gc,gd,gn):
    # Mesh import only; collision proxies are explicit and do not depend on scan
    # triangle meshes. Portal stays open; overhead box covers top coping only.
    shapes=[]
    for i,(a,b,t,h) in enumerate(segments):
        a=np.array(a);b=np.array(b);c=(a+b)/2;v=norm(b-a);shapes.append((f'Wall{i+1}',[c[0],h/2,c[1]],[np.linalg.norm(b-a)+.15,h,t],math.atan2(-v[1],v[0])))
    outer=PORTAL_WIDTH/2;r=GATE_RADIUS;t=2.04
    for s,n in [(-1,'GateLeft'),(1,'GateRight')]:
        c=gc+gd*s*(outer+r)/2;shapes.append((n,[c[0],PORTAL_H/2,c[1]],[outer-r,PORTAL_H,t],math.atan2(-gd[1],gd[0])))
    top=PORTAL_H+.26;bot=GATE_SPRING+GATE_RADIUS;shapes.append(('GateLintel',[gc[0],(bot+top)/2,gc[1]],[GATE_WIDTH,top-bot,t],math.atan2(-gd[1],gd[0])))
    out=['[gd_scene load_steps='+str(3+len(shapes))+' format=3]','','[ext_resource type="Mesh" path="res://assets/environments/svetitskhoveli/enclosure.obj" id="1_mesh"]','[ext_resource type="Material" path="res://assets/environments/svetitskhoveli/enclosure_material.tres" id="2_material"]','']
    for name,c,size,yaw in shapes:out+=['[sub_resource type="BoxShape3D" id="Shape'+name+'"]','size = '+vec(size),'']
    out+=['[node name="Enclosure" type="Node3D"]','metadata/scope = "Scan-traced footprint; simpler pre-1787 enclosure and gameplay gate are approximations, not a dated reconstruction."','','[node name="Visuals" type="MeshInstance3D" parent="."]','mesh = ExtResource("1_mesh")','material_override = ExtResource("2_material")','','[node name="Collision" type="StaticBody3D" parent="."]','collision_layer = 1','collision_mask = 0','']
    for name,c,size,yaw in shapes:out+=['[node name="'+name+'" type="CollisionShape3D" parent="Collision"]','position = '+vec(c),'rotation = '+vec([0,yaw,0]),'shape = SubResource("Shape'+name+'")','']
    return '\n'.join(out)+'\n',shapes

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('output',type=Path);a=ap.parse_args();a.output.mkdir(parents=True,exist_ok=True)
    m,segments,gc,gd,gn=build_mesh();p,n,uv,f=m.arrays();assert np.isfinite(p).all() and np.isfinite(n).all() and np.allclose(np.linalg.norm(n,axis=1),1,atol=1e-5);assert f.max()<len(p)
    export_obj(m,a.output/'enclosure.obj');Image.fromarray(make_texture()).save(a.output/'enclosure_stone.webp',quality=91,method=6)
    scene,shapes=tscn(segments,gc,gd,gn);(a.output/'enclosure.tscn').write_text(scene)
    report={'footprint_cathedral_local_xz_m':FOOTPRINT.tolist(),'cathedral_world_z':WORLD_Z,'wall_height_m':WALL_H,'wall_thickness_m':WALL_T,'gate_center_cathedral_local_xz_m':gc.tolist(),'gate_clear_width_m':GATE_WIDTH,'gate_arch_apex_m':GATE_SPRING+GATE_RADIUS,'triangles':len(f),'vertices':len(p),'visual_mesh_surfaces':1,'texture':[1024,1024],'texture_bytes':(a.output/'enclosure_stone.webp').stat().st_size,'collision_shapes':len(shapes),'bounds':[p.min(0).tolist(),p.max(0).tolist()],'historical_scope':'The 1787 fortified wall is later than the setting. Trace the scan footprint only; simpler stone enclosure, coping and gateway are period-inspired gameplay approximations; later towers, bell tower, crenellations, adjacent modern buildings and scanned street clutter omitted.'}
    (a.output/'enclosure_report.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()

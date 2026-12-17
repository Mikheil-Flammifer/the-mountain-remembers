"""Build the full, separate Svetitskhoveli compound from calibrated scan measurements.

Usage: python tools/build_svetitskhoveli_full.py SOURCE_GLB_OR_PROFILE_JSON OUTPUT_DIR
Requires NumPy, SciPy, OpenCV, Pillow, Numba and the existing offline
style_svetitskhoveli.py / build_svetitskhoveli_enclosure.py tools.
The original church is an instance of the existing scene, never re-exported.
The new enclosure remeshes scan-derived profiles; hidden/later structures are
omitted or reconstructed, not an indiscriminate import of raw photogrammetry.
"""
import argparse, math, json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import median_filter, gaussian_filter1d
import style_svetitskhoveli as src
import build_svetitskhoveli_enclosure as old
from svetitskhoveli_rubble import rubble_tile
from svetitskhoveli_chapel import build_chapel

# Calibrated cathedral-local coordinates (metres), manually traced against
# the supplied top and side projections. Positive X is a game axis, not a
# claim about the true geographic orientation of the historic site.
RING=np.array([[-50,-45.8],[64.5,-43.0],[63.3,5.5],[66.0,77.0],[11.0,79.3],[-60.1,65.2],[-55.4,5.1]],float)
# Wall runs: inferred outer crest heights (source coordinate, before the
# 2.45 m base normalization); where there is scan clutter use a median prior.
SOURCE_TOP=[8.0,8.15,9.75,10.0,9.35,8.85,8.25]
SOURCE_BASE=2.45
THICK=2.1
# The scan clearly shows five round towers; the sixth, obscured by later
# building fabric, is a documented-count-inspired approximate north projection.
TOWERS=[('RoundNorthWest',[-50.8,-46.2],3.45,9.7),('RoundWest',[-56.0,5.4],3.35,9.9),('RoundSouthWest',[-60.3,65.4],3.65,10.2),('RoundSouth', [11.3,81.0],2.8,10.7),('RoundSouthEast',[66.0,78.0],4.0,13.0),('RoundNorthApprox',[-18.5,-44.9],2.65,9.25)]
# Both interrupt the wall, only the gatehouse has a through passage.
GATE = dict(name='MedievalGatehouse',z=16.1,width=5.8,outer=13.0,spring=3.1,depth=5.4,top=10.0,roof=True)
CHAPEL = dict(name='WallChapel', z=39.0, outer=9.6, depth=10.8, top=8.0)

def norm(a):return np.asarray(a,float)/max(1e-9,np.linalg.norm(a))
def xyz(p,y):return np.array([p[0],y,p[1]],float)
def right(v):return np.array([v[1],-v[0]])
def fmt(x):return old.fmt(x)
def vec(x):return old.vec(x)

class Mesh(old.Mesh):
    def add(self, pts, desired=None, uv=None, scale=4.):
        p=np.asarray(pts,float)
        if desired is None: desired=norm(np.cross(p[1]-p[0],p[2]-p[0]))
        if uv is None:
            return self.face(p,desired,scale=scale)
        self.poly(p,np.asarray(uv,float),desired)
    def arrays(self):
        return np.asarray(self.p,np.float32),np.asarray(self.n,np.float32),np.asarray(self.uv,np.float32),np.asarray(self.idx,np.int32).reshape(-1,3)

# Independent OBJ attribute indices reduce file size without changing surface
# normals, texture coordinates or geometry. Each file imports as one mesh.
def export_obj(mesh,path):
    p,n,uv,tri=mesh.arrays()
    pp,ip=np.unique(np.round(p,5),axis=0,return_inverse=True)
    nn,inn=np.unique(np.round(n,5),axis=0,return_inverse=True)
    tt,it=np.unique(np.round(uv,6),axis=0,return_inverse=True)
    with path.open('w',encoding='ascii',newline='\n') as f:
        f.write('# Living Fresco / source-calibrated full compound\no '+path.stem+'\n')
        for v in pp:f.write('v '+' '.join(fmt(x) for x in v)+'\n')
        for v in tt:f.write('vt '+fmt(v[0])+' '+fmt(1-v[1])+'\n')
        for v in nn:f.write('vn '+' '.join(fmt(x) for x in v)+'\n')
        for a in tri:f.write('f '+' '.join(f'{ip[i]+1}/{it[i]+1}/{inn[i]+1}' for i in a)+'\n')
    return len(tri),len(pp),path.stat().st_size

def box(mesh,c,d,n,w,t,y0,y1):
    old.box(mesh,np.asarray(c),np.asarray(d),np.asarray(n),w/2,t/2,y0,y1)

def horizontal(mesh, corners, y, sign=1):
    mesh.face([xyz(c,y) for c in corners],[0,sign,0])

def extrude_profile(mesh, a,b,d0,d1, y0,y1, normal):
    old.band(mesh,a,b,d0,d1,y0,y1,normal)

def profile_band(mesh,a,b,normal,lo,hi,y0,y1):
    # Thickness interval measured across a line. y0/y1 can vary at endpoints.
    A=a+normal*lo;B=b+normal*lo;C=a+normal*hi;D=b+normal*hi
    d=norm(b-a);ax=xyz(d,0);nn=xyz(normal,0)
    if np.isscalar(y0): y0=[y0,y0]
    if np.isscalar(y1): y1=[y1,y1]
    mesh.face([xyz(C,y0[0]),xyz(D,y0[1]),xyz(D,y1[1]),xyz(C,y1[0])],nn,ax)
    mesh.face([xyz(B,y0[1]),xyz(A,y0[0]),xyz(A,y1[0]),xyz(B,y1[1])],-nn,ax)
    mesh.face([xyz(A,y1[0]),xyz(C,y1[0]),xyz(D,y1[1]),xyz(B,y1[1])],[0,1,0])
    # Ends omitted between continuous sections; only gate-side ends are capped separately.

def merlon(mesh,c,d,n,width,thickness,bottom,height,depth_shift=0.):
    # Chamfered cap, not a chunky cartoon cube. Each merlon is a small stone
    # prism with a broad crown and two clipped shoulders; no modern fixtures.
    poly=np.array([[-width/2,0],[width/2,0],[width/2,height*.69],[width*.31,height],[-width*.31,height],[-width/2,height*.69]])
    def q(u,y,s):return xyz(c+d*u+n*(depth_shift+s*thickness*.5),bottom+y)
    for s in [-1,1]:mesh.face([q(u,y,s) for u,y in poly],xyz(n*s,0),xyz(d,0))
    for i in range(len(poly)):
        u,y=poly[i];v,z=poly[(i+1)%len(poly)];delta=poly[(i+1)%len(poly)]-poly[i];normal=norm(np.array([d[0]*delta[1],-delta[0],d[1]*delta[1]]))
        mesh.face([q(u,y,-1),q(v,z,-1),q(v,z,1),q(u,y,1)],normal)

# Scan-derived cross sections. Upper geometry uses samples of the actual
# wall point cloud, not the modern buildings. Trim top outliers and use a
# prior where buildings/trees obscure the wall. We recover crest elevation
# and modest position deviations; crenellation spacing is reconstructed from
# the visible source rhythm, not a claim of every individual historic merlon.
def measured_profile(points, i, a,b):
    d=norm(b-a);n=right(d);length=np.linalg.norm(b-a);local=points[:,[0,2]]-a;t=local@d;across=local@n
    prior=SOURCE_TOP[i];sel=(t>=-1)&(t<=length+1)&(abs(across)<3.7)&(points[:,1]>prior-1.8)&(points[:,1]<prior+1.55)
    tt=t[sel];dd=across[sel];yy=points[sel,1];order=np.argsort(tt);tt=tt[order];dd=dd[order];yy=yy[order]
    nodes=np.linspace(0,length,max(3,int(length/2.5)+1));hs=[];offs=[];counts=[]
    for q in nodes:
        l,r=np.searchsorted(tt,[q-1.4,q+1.4]);h=yy[l:r];s=dd[l:r];counts.append(len(h))
        if len(h)>25:
            top=np.percentile(h,88);hs.append(float(np.clip(top,prior-1.15,prior+.65)))
            # Crest shift bounded to the traced footprint. It preserves small
            # asymmetry while refusing modern roof/vegetation offsets.
            offs.append(float(np.clip(np.median(s[h>top-.55]),-.65,.65)))
        else:hs.append(prior);offs.append(0.)
    hs=gaussian_filter1d(median_filter(hs,size=3),1);offs=gaussian_filter1d(median_filter(offs,size=3),1)
    # At joins keep the surveyed vertices rather than introduce open corners.
    offs[0]=offs[-1]=0
    return nodes,hs,offs,counts

def make_geometry(points, profiles=None):
    stone=Mesh();roof=Mesh();dark=Mesh();shapes=[];records=[];bays=[]
    def add_box(name,c,d,w,t,h,base=0.):
        shapes.append(dict(name=name,kind='box',center=[float(c[0]),float(base+h/2),float(c[1])],size=[float(w),float(h),float(t)],yaw=float(math.atan2(-d[1],d[0]))))
    def add_cyl(name,c,r,h):shapes.append(dict(name=name,kind='cylinder',center=[float(c[0]),h/2,float(c[1])],radius=float(r),height=float(h)))
    # Gate centers measured along the positive-X wall's line.
    ga,gb=RING[2],RING[3];gd=norm(gb-ga);gn=right(gd)
    for gate in (GATE, CHAPEL):
        g=gate.copy();g['center']=ga+(gb-ga)*((g['z']-ga[1])/(gb[1]-ga[1]));g['along']=float((g['center']-ga)@gd);bays.append(g)
    for i,a in enumerate(RING):
        b=RING[(i+1)%len(RING)];d=norm(b-a);n=right(d);L=float(np.linalg.norm(b-a))
        if profiles is None:
            nodes,h,off,counts=measured_profile(points,i,a,b)
        else:
            samples=profiles[i]["samples"]
            nodes,h,off,counts=(np.array([row[key] for row in samples]) for key in
                                ("t","source_crest_y","offset","point_count"))
        nodes,h,off=(np.round(values,3) for values in (nodes,h,off))
        nodes[0],nodes[-1]=0,L
        def pt(t):return a+d*t+n*np.interp(t,nodes,off)
        def crest(t):return float(np.interp(t,nodes,h)-SOURCE_BASE)
        ranges=[(0,L)]
        if i==2:
            ranges=[];start=0
            for g in bays:
                ranges.append((start,g['along']-g['outer']/2));start=g['along']+g['outer']/2
            ranges.append((start,L))
        for j,(lo,hi) in enumerate(ranges):
            # Meter-scale terrain/height reconstruction, with wider base and
            # a continuous upper walk. Small mitre overlaps are hidden by towers.
            ts=np.unique(np.r_[lo,nodes[(nodes>lo)&(nodes<hi)],hi]);total=0
            for k in range(len(ts)-1):
                t0,t1=ts[k:k+2];p,q=pt(t0),pt(t1);h0,h1=crest(t0),crest(t1)
                b0,b1=h0-1.08,h1-1.08
                profile_band(stone,p,q,n,-THICK/2,THICK/2,-.15,[b0,b1])
                profile_band(stone,p,q,n,-THICK/2-.11,THICK/2+.11,-.15,.32)
                # Upper stone parapet (outward), lower inner lip, and string course.
                profile_band(stone,p,q,n,THICK/2-.62,THICK/2+.025,[b0-.015,b1-.015],[h0-.69,h1-.69])
                profile_band(stone,p,q,n,THICK/2-.69,THICK/2+.10,[h0-.83,h1-.83],[h0-.69,h1-.69])
                profile_band(stone,p,q,n,-THICK/2-.025,-THICK/2+.39,[b0-.02,b1-.02],[b0+.36,b1+.36])
                total+=1
            # Cap the open ends at gate abutments. No floating walls.
            for t,sg in [(lo,-1),(hi,1)]:
                p=pt(t);h0=crest(t)-1.08;stone.face([xyz(p-n*THICK/2,-.15),xyz(p+n*THICK/2,-.15),xyz(p+n*THICK/2,h0),xyz(p-n*THICK/2,h0)],xyz(d*sg,0),xyz(n,0))
            # The late-medieval precinct is an interpretation. Keep the long runs
            # plain and reserve stronger parapets for the approaches to the gates.
            if i == 2:
                for t in np.arange(lo+.84,hi-.3,1.72):
                    if min(abs(t-g["along"]) for g in bays) < 15:
                        merlon(stone,pt(t),d,n,.91,.68,crest(t)-.70,.61,THICK/2-.28)
            # A small number of collision boxes over the straight wall runs.
            # Inset from stone exterior, do not cap the gate opening.
            center=(a+d*lo+a+d*hi)/2;add_box(f'Wall{i+1}_{j+1}',center,d,hi-lo+.03,THICK+.15,float(max(crest(lo),crest(hi))-.60))
        records.append(dict(edge=i+1,start=a.tolist(),end=b.tolist(),source_sample_count=int(sum(counts)),samples=[dict(t=round(float(t),3),source_crest_y=round(float(y),3),offset=round(float(x),3),point_count=int(c)) for t,y,x,c in zip(nodes,h,off,counts)],source_top_prior=SOURCE_TOP[i]))
    # Round towers. The source outer ring and height determine diameter and
    # massing; geometry is cleaned/reconstructed, with stepped plinth and
    # circular wall-walk, no scan vehicles, trees, lighting or modern roof.
    for k,(name,c,r,source_h) in enumerate(TOWERS):
        c=np.array(c,float);h=source_h-SOURCE_BASE;N=24 if r>=3.4 else 20;phase=.035*k
        angles=np.arange(N+1)*2*np.pi/N+phase;rad=np.column_stack([np.cos(angles),np.sin(angles)])
        # Slight battered profile, broad medieval masonry silhouette.
        levels=[(-.18,r+.18),(.38,r+.19),(1.0,r),(h-1.26,r*.97),(h-1.10,r*1.01),(h-.66,r*1.01)]
        for j in range(N):
            u,v=rad[j:j+2];nn=norm(u+v);ax=norm(v-u);uu=j*(2*np.pi*r/N)/4;vv=(j+1)*(2*np.pi*r/N)/4
            for m in range(len(levels)-1):
                y0,r0=levels[m];y1,r1=levels[m+1]
                stone.add([xyz(c+u*r0,y0),xyz(c+v*r0,y0),xyz(c+v*r1,y1),xyz(c+u*r1,y1)],xyz(nn,0),[[uu,-y0/4],[vv,-y0/4],[vv,-y1/4],[uu,-y1/4]])
            ri=r*.76;ro=r*1.01
            stone.face([xyz(c+u*ri,h-.66),xyz(c+u*ro,h-.66),xyz(c+v*ro,h-.66),xyz(c+v*ri,h-.66)],[0,1,0])
            stone.face([xyz(c+v*ri,h-1.25),xyz(c+u*ri,h-1.25),xyz(c+u*ri,h-.66),xyz(c+v*ri,h-.66)],xyz(-nn,0),xyz(ax,0))
            stone.face([xyz(c,h-1.25),xyz(c+u*ri,h-1.25),xyz(c+v*ri,h-1.25)],[0,1,0])
        count=max(8,round(2*np.pi*r/1.68));pitch=2*np.pi*r/count
        for j in range(count):
            theta=(j+.5)*2*np.pi/count+phase;n=np.array([math.cos(theta),math.sin(theta)]);d=np.array([-n[1],n[0]])
            merlon(stone,c+n*r*.90,d,n,pitch*.62,r*.24,h-.67,.69)
        # Narrow medieval-style slit recesses, a visual interpretation, not
        # copied firearm fittings. Stone material surrounds the dark recesses.
        for j in range(4):
            theta=(j+.13)*np.pi/2;nn=np.array([math.cos(theta),math.sin(theta)]);d=np.array([-nn[1],nn[0]])
            q=c+nn*(r*1.003+.025);y=h-2.85;w=.24
            dark.face([xyz(q-d*w/2,y-.52),xyz(q+d*w/2,y-.52),xyz(q+d*w/2,y+.46),xyz(q-d*w/2,y+.46)],xyz(nn,0),xyz(d,0))
        add_cyl(name,c,r,h)
    # Two rectangular defensive projections visible along the scan's north
    # side; no copied later palace or metal roof. Approximate dimensions.
    for name,c,w,t,h in [('RectNorthEast',[64.5,-43.0],7.0,6.6,6.7),('RectNorth',[25.4,-43.9],5.2,4.7,6.4)]:
        c=np.array(c,float);d=np.array([1.,0.]);n=np.array([0.,-1.]);box(stone,c,d,n,w,t,-.1,h-.72);box(stone,c,d,n,w+.32,t+.32,h-1.0,h-.72)
        for d0,n0,L,W in [(d,n,w,t),(d,-n,w,t),(n,d,t,w),(n,-d,t,w)]:
            count=max(3,int(L/1.25));step=L/count
            for k in range(count):merlon(stone,c+d0*(-L/2+(k+.5)*step),d0,n0,step*.62,.67,h-.73,.73,W/2-.2)
        add_box(name,c,d,w,t,h)
    # Main gatehouse with an open arch; only masonry, timber/terracotta
    # appearance. Upper niches and archivolts are restrained and Georgian
    # in rhythm. No modern belfry, doors, scaffolding or power equipment.
    def arch_house(g):
        c=g['center'];d=gd;n=gn;outer=g['outer']/2;r=g['width']/2;spring=g['spring'];H=g['top'];dep=g['depth']/2
        def gp(u,y,t):return xyz(c+d*u+n*t,y)
        def dressed(points,normal,block):
            u=(block%4)*.25
            stone.add(points,normal,[[u+.004,.872],[u+.246,.872],[u+.246,.753],[u+.004,.753]])
        for s in [-1,1]:box(stone,c+d*s*(outer+r)/2,d,n,outer-r,dep*2,-.13,H)
        for j in range(20):
            q0,q1=np.pi*np.array([j,j+1])/20;u0,u1=r*np.cos([q0,q1]);y0,y1=spring+r*np.sin([q0,q1]);rr=r+.44
            for s in [-1,1]:
                z=s*dep
                stone.face([gp(u0,y0,z),gp(u1,y1,z),gp(u1,H,z),gp(u0,H,z)],xyz(n*s,0),xyz(d,0))
                # A small joint between wedge stones reveals the continuous arch just behind.
                joint=.008
                p0,p1=q0+joint,q1-joint
                dep2=s*(dep+.18 + (.09 if j in (9,10) else 0))
                v0,v1=rr*np.cos([p0,p1]);z0,z1=spring+rr*np.sin([p0,p1]);
                dressed([gp(r*np.cos(p0),spring+r*np.sin(p0),dep2),gp(r*np.cos(p1),spring+r*np.sin(p1),dep2),gp(v1,z1,dep2),gp(v0,z0,dep2)],xyz(n*s,0),j)
                q=(q0+q1)/2;ns=[-d[0]*math.cos(q),-math.sin(q),-d[1]*math.cos(q)]
                stone.face([gp(u0,y0,z),gp(u1,y1,z),gp(u1,y1,dep2),gp(u0,y0,dep2)],ns)
            q=(q0+q1)/2;ns=[-d[0]*math.cos(q),-math.sin(q),-d[1]*math.cos(q)]
            stone.face([gp(u0,y0,-dep),gp(u0,y0,dep),gp(u1,y1,dep),gp(u1,y1,-dep)],ns)
        for s in [-1,1]:
            # Real opening's vertical jamb is faced in stone, with slim trim.
            box(stone,c+d*s*(r+.16),d,n,.32,2*dep+.27,-.1,spring+.01)
            for side in [-1,1]:
                for course in range(6):
                    low,high=spring*course/6+.014,spring*(course+1)/6-.014
                    end=s*(r+.44+.12*(course%2))
                    depth=side*(dep+.18)
                    dressed([gp(s*r,low,depth),gp(end,low,depth),
                             gp(end,high,depth),gp(s*r,high,depth)],xyz(n*side,0),course)
            add_box(g['name']+('PierA' if s<0 else 'PierB'),c+d*s*(outer+r)/2,d,outer-r,2*dep,H)
        add_box(g['name']+'Top',c,d,g['width'],2*dep,max(.2,H-spring-r),spring+r)
        box(stone,c,d,n,2*outer+.23,2*dep+.25,H-.22,H+.10)
        # Upper niches are shallow recess indications, not playable rooms.
        for s in [-1,1]:
            for u in [-2.2,0,2.2]:
                base=spring+r+.6;w=.78;rh=.60;sh=1.02;depth=s*(dep+.013)
                poly=[gp(u-w/2,base,depth),gp(u+w/2,base,depth),gp(u+w/2,base+sh,depth)]
                for a in np.linspace(0,np.pi,9)[1:]:poly.append(gp(u+(w/2)*math.cos(a),base+sh+(w/2)*math.sin(a),depth))
                dark.face(poly,xyz(n*s,0),xyz(d,0))
        hip_roof(roof,c,d,n,outer*2+.65,2*dep+.7,H+.10,2.10)
    def hip_roof(mesh,c,d,n,w,t,y,h):
        a=c-d*w/2+n*t/2;b=c+d*w/2+n*t/2;cc=c+d*w/2-n*t/2;e=c-d*w/2-n*t/2;r1=c-d*max(.15,(w-t)/2);r2=c+d*max(.15,(w-t)/2)
        for pp,normv in [([xyz(a,y),xyz(b,y),xyz(r2,y+h),xyz(r1,y+h)],xyz(n,0)+np.array([0,1,0])),([xyz(b,y),xyz(cc,y),xyz(r2,y+h)],xyz(d,0)+np.array([0,1,0])),([xyz(cc,y),xyz(e,y),xyz(r1,y+h),xyz(r2,y+h)],xyz(-n,0)+np.array([0,1,0])),([xyz(e,y),xyz(a,y),xyz(r1,y+h)],xyz(-d,0)+np.array([0,1,0]))]:
            mesh.face(pp,normv,scale=3.)
    gate, chapel = bays
    arch_house(gate)
    add_box(chapel['name'], chapel['center'], gd, chapel['outer'], chapel['depth'], chapel['top'])
    # Documented medieval palace remains (Melchizedek I). The low trace is
    # based on the visible masonry lines in the supplied courtyard. The
    # roofed range is an OPTIONAL historical-interpretation massing, not the
    # later Anton II palace or the modern roofed wall buildings from the scan.
    # It is deliberately small, built of stone and clay, attached to the wall.
    ruin_segments=[([-52.8,28.7],[-42.2,29.8],1.0,1.25),([-42.2,29.8],[-44.7,57.9],1.05,1.4),([-44.7,57.9],[-51.2,58.1],.95,1.1),([-44.7,57.9],[-26.0,61.4],.92,.95),([-50.3,48.0],[-43.9,49.2],.85,.85)]
    for i,(a,b,t,h) in enumerate(ruin_segments):
        a=np.array(a);b=np.array(b);d=norm(b-a);n=right(d);c=(a+b)/2;L=np.linalg.norm(b-a);box(stone,c,d,n,L,t,-.1,h);add_box('PalaceRemains'+str(i+1),c,d,L,t,h)
    # A restrained west-wall masonry range, aligned to the trace. New
    # interpretive structure rather than an imported modern building.
    range_c=np.array([-54.0,40.4]);range_d=norm(np.array([-.09,1.]));range_n=right(range_d);rw=17.5;rt=5.6;rh=4.4
    box(stone,range_c,range_d,range_n,rw,rt,-.12,rh);box(stone,range_c,range_d,range_n,rw+.12,rt+.12,rh-.18,rh+.05);hip_roof(roof,range_c,range_d,range_n,rw+.52,rt+.52,rh+.05,1.7)
    # A few arched door/window recesses on the courtyard-facing side. The
    # range is a closed exterior volume (no invented interior).
    for u in [-5.7,-1.9,1.9,5.7]:
        width=.83 if abs(u)>2 else 1.05;h0=1.05 if abs(u)>2 else .06;h1=2.45 if abs(u)>2 else 2.8
        q=range_c+range_d*u+range_n*(rt/2+.018);rad=width/2;spring=h1-rad
        pp=[xyz(q-range_d*rad,h0),xyz(q+range_d*rad,h0),xyz(q+range_d*rad,spring)]
        for ang in np.linspace(0,np.pi,9)[1:]:pp.append(xyz(q+range_d*rad*np.cos(ang),spring+rad*np.sin(ang)))
        dark.face(pp,xyz(range_n,0),xyz(range_d,0))
    add_box('PalaceRange',range_c,range_d,rw,rt,rh)
    report={'footprint_cathedral_local_xz_m':RING.tolist(),'source_base_normalization_m':SOURCE_BASE,'wall_width_m':THICK,'wall_profile_records':records,'round_towers':[{'name':n,'center':c,'radius':r,'source_top_y':h,'inferred_position':n.endswith('Approx')} for n,c,r,h in TOWERS],'rectangular_projections':2,'gateways':[{**gate,'center':gate['center'].tolist()}],'wall_chapel':{**chapel,'center':chapel['center'].tolist()},'palace_remains_segments':[[a,b,t,h] for a,b,t,h in ruin_segments],'palace_range_interpretation':{'center':range_c.tolist(),'size':[rw,rt,rh]},'collision_proxies':len(shapes),'historical_scope':'The earlier enclosure, medieval gate and Melchizedek palace remains are documented. The game uses long plain curtain walls, one gatehouse, an interpretive wall chapel and an interpretive roofed range. The footprint and tower positions reference the surviving, principally 1787 circuit. No modern source buildings, cars, roads, trees or scaffolding included. The castle perimeter uses sampled scan crest profiles and reconstructed clean geometry, not raw unfiltered scan triangles.'}
    return stone,roof,dark,shapes,report

# The enclosure and clay roof use two tiled textures baked offline.
def textures(out):
    rubble_tile().save(out/'fortress_stone.webp',quality=91,method=6)
    y,x=np.mgrid[:512,:512].astype(np.float32);x=x/512*3;y=y/512*3
    # Repeating terracotta tile surface with broad painted highlights.
    row=np.floor(y/.6);u=x/.25;seam=1-src.smoothstep(.018,.055,np.minimum(np.mod(y,.6),.6-np.mod(y,.6)));rib=.5+.5*np.cos(2*np.pi*u);delta=(src.hash2(np.floor(u),row)-.5)*16+rib*18-seam*12
    c=np.array([169,105,69],float)+delta[...,None]*[1,.84,.64];Image.fromarray(np.uint8(np.clip(c,0,255))).save(out/'fortress_roof.webp',quality=90,method=6)
    return {'stone_texture':[1024,1024],'roof_texture':[512,512],'stone_method':'Offline periodic rubble courses, lime mortar and baked bevels.'}

def scene(shapes):
    r=['[gd_scene load_steps='+str(9+len(shapes))+' format=3]','','[ext_resource type="Mesh" path="res://assets/environments/svetitskhoveli_full/fortifications.obj" id="1_stone_mesh"]','[ext_resource type="Mesh" path="res://assets/environments/svetitskhoveli_full/roof_tiles.obj" id="2_roof_mesh"]','[ext_resource type="Mesh" path="res://assets/environments/svetitskhoveli_full/recesses.obj" id="3_recess_mesh"]','[ext_resource type="Material" path="res://assets/environments/svetitskhoveli_full/enclosure_stone.tres" id="4_stone"]','[ext_resource type="Material" path="res://assets/environments/svetitskhoveli_full/fortress_roof.tres" id="5_roof"]','[ext_resource type="Mesh" path="res://assets/environments/svetitskhoveli_full/wall_chapel.obj" id="6_chapel"]','[ext_resource type="Material" path="res://assets/environments/svetitskhoveli_full/chapel_sandstone.tres" id="7_sandstone"]','', '[sub_resource type="StandardMaterial3D" id="Recess"]','albedo_color = Color(0.17, 0.115, 0.07, 1)','roughness = 1.0','']
    for i,s in enumerate(shapes):
        if s['kind']=='box':r+=['[sub_resource type="BoxShape3D" id="Shape'+str(i)+'"]','size = '+vec(s['size']),'']
        else:r+=['[sub_resource type="CylinderShape3D" id="Shape'+str(i)+'"]','height = '+fmt(s['height']),'radius = '+fmt(s['radius']),'']
    r+=['[node name="Fortifications" type="Node3D"]','metadata/scope = "Late-17th-century game interpretation of the earlier enclosure using a scan-informed footprint and tower positions."','','[node name="Stone" type="MeshInstance3D" parent="."]','mesh = ExtResource("1_stone_mesh")','material_override = ExtResource("4_stone")','','[node name="Roofs" type="MeshInstance3D" parent="."]','mesh = ExtResource("2_roof_mesh")','material_override = ExtResource("5_roof")','','[node name="Recesses" type="MeshInstance3D" parent="."]','mesh = ExtResource("3_recess_mesh")','material_override = SubResource("Recess")','cast_shadow = 0','','[node name="Collision" type="StaticBody3D" parent="."]','collision_layer = 1','collision_mask = 0','']
    for i,s in enumerate(shapes):
        r+=['[node name="'+s['name']+'" type="CollisionShape3D" parent="Collision"]','position = '+vec(s['center'])]
        if s['kind']=='box':r+=['rotation = '+vec([0,s['yaw'],0])]
        r+=['shape = SubResource("Shape'+str(i)+'")','']
    r += ['[node name="WallChapel" type="MeshInstance3D" parent="."]',
          'mesh = ExtResource("6_chapel")', 'material_override = ExtResource("7_sandstone")']
    return '\n'.join(r)+'\n'

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,help='Calibrated GLB, or saved full_complex_report.json')
    parser.add_argument('output',type=Path)
    args=parser.parse_args()
    out=args.output
    out.mkdir(parents=True,exist_ok=True)
    if args.source.suffix.lower()=='.json':
        saved=json.loads(args.source.read_text())
        if saved['source_glb_sha256'] != src.SOURCE_SHA:
            raise ValueError('Unexpected scan profile source')
        stone,roof,dark,shapes,report=make_geometry(None,saved['wall_profile_records'])
    else:
        p,_,_,_=src.load_source(args.source)
        stone,roof,dark,shapes,report=make_geometry(p)
    report['source_glb_sha256']=src.SOURCE_SHA
    report['textures']=textures(out)
    report['meshes']={}
    chapel = Mesh()
    build_chapel(chapel, report['wall_chapel'], norm(RING[3]-RING[2]))
    for name,mesh in [('fortifications',stone),('roof_tiles',roof),('recesses',dark),('wall_chapel',chapel)]:
        q,n,uvv,faces=mesh.arrays();assert np.isfinite(q).all() and np.isfinite(n).all() and np.isfinite(uvv).all();assert np.allclose(np.linalg.norm(n,axis=1),1,atol=1e-4);assert faces.min()>=0 and faces.max()<len(q)
        area=np.linalg.norm(np.cross(q[faces[:,1]]-q[faces[:,0]],q[faces[:,2]]-q[faces[:,0]]),axis=1);assert area.min()>1e-8,(name,area.min())
        count,vertices,size=export_obj(mesh,out/(name+'.obj'));report['meshes'][name]={'triangles':count,'unique_positions':vertices,'bytes':size,'bounds':[q.min(0).tolist(),q.max(0).tolist()]};print(name,report['meshes'][name],flush=True)
        np.savez(out/(name+'_preview.npz'),p=q,n=n,uv=uvv,f=faces)
    (out/'fortifications.tscn').write_text(scene(shapes));report['collision_shapes']=shapes
    (out/'full_complex_report.json').write_text(json.dumps(report,indent=2)+'\n')
    print('Collisions',len(shapes),'triangles',sum(q['triangles'] for q in report['meshes'].values()),flush=True)
if __name__=='__main__':main()

"""Rebuild the measured church volumes as three static glTF meshes, Y up."""
import argparse
from pathlib import Path
from math import pi, sin, cos, tan
import json
import numpy as np
import material
from mesh import Mesh, Facade, UP, STONE, TRIM, TILE, WOOD
from detail import arch, threshold, relief, band

ROOT = Path(__file__).resolve().parents[2] / 'assets/environments/jvari'


def rotate(p,turn):
    x,z = p
    for i in range(turn%4):
        x,z = z,-x
    return np.array([x,z])


def point(p,y):
    return np.array([p[0],y,p[1]])


def ring(mesh,a,b,y,height,depth,tone):
    f = Facade(mesh,a,b)
    f.block(0,y,2*f.half+depth*.72,height,depth,depth+.023,tone)


def cornice(mesh,a,b,y,rich=False):
    if mesh.lod==2:
        return
    ring(mesh,a,b,y-.094,.19,.16,.76)
    if mesh.lod==0:
        ring(mesh,a,b,y-.226,.08,.094,.56)
        ring(mesh,a,b,y-.264,.046,.046,.90)
        if rich:
            f = Facade(mesh,a,b)
            n = round(f.half*6)
            for i in range(n):
                f.block((2*(i+.5)/n-1)*f.half,y-.33,.16,.132,.09,.096,.73)


def roof(mesh,a,b,c,d,y,top):
    # Lower edge left/right, then upper edge right/left.
    w = np.linalg.norm(b-a)
    ridge = np.linalg.norm(d-c)
    length = np.linalg.norm((d+c-b-a)*.5)
    p = [point(a,y),point(b,y),point(c,top)]
    uv = [(0,length),(w,length),((w+ridge)*.5,0)]
    if ridge>.001:
        p.append(point(d,top))
        uv.append(((w-ridge)*.5,0))
    mesh.face(p,.87,TILE,uv)
    f = Facade(mesh,a,b)
    f.plane([(-f.half,y-.122),(f.half,y-.122),(f.half,y),(-f.half,y)],0,.51,TILE)
    mesh.face([f.at(-f.half,y-.122),f.at(f.half,y-.122),
               f.at(f.half,y-.122,-.44),f.at(-f.half,y-.122,-.44)],.34)


def ridge(mesh,a,b,r):
    if mesh.lod==2:
        return
    v = b-a
    v /= np.linalg.norm(v)
    x = np.cross(v,UP)
    x /= np.linalg.norm(x)
    y = np.cross(x,v)
    n = 6 if mesh.lod==0 else 3
    strip = [r*(x*cos(i*pi/n)+y*sin(i*pi/n)) for i in range(n+1)]
    for p,q in zip(strip,strip[1:]):
        mesh.face([a+p,b+p,b+q,a+q],.86,TILE)
    mesh.face([a+p for p in strip],.65,TILE)


def flank(mesh,turn,side):
    # Aisle bays on either side of the recessed south and north elevations.
    def p(x,z): return rotate((x*side,z),turn)
    def wall(x1,z1,x2,z2,top,shade=1.):
        a,b = p(x1,z1),p(x2,z2)
        if side<0:
            a,b = b,a
        f = Facade(mesh,a,b)
        f.wall(.42,top,shade)
        cornice(mesh,a,b,top)
        if mesh.lod<2:
            ring(mesh,a,b,.68,.17,.085,.71)
        return f
    front = wall(4.45,6.64,8.24,6.64,8.78)
    if turn==0 and side<0:
        arch(front,0,.605,2.78,1.01,.123,door=True)
    arch(front,0,4.32,5.84,.41)
    end = wall(8.24,6.64,8.24,3.04,8.78)
    Facade(mesh,p(8.24,3.04),p(7.92,3.04)).wall(.4,9.92,.81)
    arch(end,0,4.24,6.13,.38)
    if turn==0 and side>0 or turn==2 and side<0:
        relief(end,0,6.98,.76,.07,0)
    # The raking gable closes the end below the lean-to roof.
    for x in [8.24,4.45]:
        a,b = p(x,6.64),p(x,3.04)
        mesh.face([point(a,8.735),point(b,8.735),point(b,10.055)],.78,STONE,
                  [(0,1.32),(3.6,1.32),(3.6,0)])
    a,b,c,d = p(2.57,6.89),p(8.49,6.89),p(8.49,2.94),p(2.57,2.94)
    if side<0:
        a,b,c,d = b,a,d,c
    roof(mesh,a,b,c,d,8.84,10.13)
    ridge(mesh,point(p(8.46,6.89),8.84),point(p(8.46,2.85),10.13),.075)
    # The tall paired blind niches have darker inset stone and a vaulted head.
    wall(4.45,5.35,4.45,6.64,8.76,.74)
    a,b = p(2.63,5.35),p(4.45,5.35)
    if side<0:
        a,b=b,a
    rear = Facade(mesh,a,b)
    rear.wall(.4,9.6,.49)
    niche = Facade(mesh,p(2.63,6.63),p(4.45,6.63)) if side>0 else Facade(mesh,p(4.45,6.63),p(2.63,6.63))
    n = [12,6,4][mesh.lod]
    for i in range(n):
        t,s = pi*i/n,pi*(i+1)/n
        v,w = (.91*cos(t),6.68+.91*sin(t)),(.91*cos(s),6.68+.91*sin(s))
        # Keep joints continuous across the spandrel.
        polygon = [w,v,(v[0],8.76),(w[0],8.76)]
        mesh.face([niche.at(*q) for q in polygon],.88,None,
                  [((256+x*108)/2048,(1502-(y+.48)*108)/2048) for x,y in polygon])
        niche.reveal([v,w],-1.3,0,.46)
    cornice(mesh,a+(p(0,1.28)),b+(p(0,1.28)),8.76)
    if mesh.lod<2:
        band(niche,0,6.68,.899,.13,.093,.87,n,True)
    # Set a narrow pier just inside the blind vault where it meets the arm.
    inner = Facade(mesh,p(2.66,6.25),p(2.66,6.65))
    inner.wall(.46,8.75,.72)
    # Recessed end to the lean-to eave.
    a,b=p(2.57,6.89),p(2.57,5.3)
    mesh.face([point(a,8.84),point(b,9.36),point(b,8.70),point(a,8.71)],.48)


def apse(mesh,turn):
    south = turn==0
    east = turn==1
    long_side = turn%2==1
    width = 3.04 if long_side else 2.66
    depth = 9.19 if long_side else 7.58
    shoulder = 7.92 if long_side else 6.25
    eave = 10.34 if long_side else 10.17
    peak = 11.55 if long_side else 11.13
    # Three facets terminating each arm, measured from sections of the scan.
    def p(x,z): return rotate((x,z),turn)
    corners = [p(-width,4.38),p(-width,shoulder),p(-1.01,depth),
               p(1.01,depth),p(width,shoulder),p(width,4.38)]
    edge = [p(-width-.22,4.32),p(-width-.22,shoulder+.12),p(-1.09,depth+.24),
            p(1.09,depth+.24),p(width+.22,shoulder+.12),p(width+.22,4.32)]
    hip = p(0,shoulder-.42)
    high = [p(0,4.34),hip,hip,hip,hip,p(0,4.34)]
    for i,(a,b) in enumerate(zip(corners,corners[1:])):
        f=Facade(mesh,a,b)
        f.wall(.42,eave)
        cornice(mesh,a,b,eave,True)
        if mesh.lod<2:
            if not (i==2 and turn%2==0):
                ring(mesh,a,b,.72,.23,.095,.78)
        if i in (1,2,3):
            if east or i==2:
                arch(f,0,5.02 if south else 4.13,7.81 if south else 6.99,.46 if south else .40)
            if east:
                relief(f,0,8.13,1.2,.097,[1,2,2][i-1])
            if i==2 and south:
                threshold(f)
                relief(f,0,8.88,.91,.087,0)
            if i==2 and turn==2:
                arch(f,0,.61,3.05,1.22,door=True)
        roof(mesh,edge[i],edge[i+1],high[i+1],high[i],eave+.087,peak)
        if i>0:
            ridge(mesh,point(edge[i],eave+.08),point(hip,peak),.083)
    ridge(mesh,point(hip,peak),point(p(0,4.36),peak),.108)


def drum(mesh):
    half = 4.5
    # Short stone transition from the square crossing to an eight-sided drum.
    for turn in range(4):
        a,b = rotate((-half,half),turn),rotate((half,half),turn)
        f=Facade(mesh,a,b)
        f.wall(8.49,12.04,.91)
        cornice(mesh,a,b,12.04)
        a,b,c = [rotate(x,turn) for x in ((4.66,4.66),(4.66,1.54),(1.54,4.66))]
        mesh.face([point(a,12.10),point(b,12.49),point(c,12.49)],.82,TILE)
        for e in [b,c]:
            mesh.face([point(a,12.1),point(e,12.49),point(e,11.98),point(a,11.98)],.56,TRIM)
        ridge(mesh,point(a,12.1),point(rotate((3.1,3.1),turn),12.5),.076)
    def outline(radius,i):
        a = (i-.5)*pi/4
        return np.array([sin(a),cos(a)])*radius/cos(pi/8)
    for i in range(8):
        a,b = outline(4.47,i),outline(4.47,i+1)
        f=Facade(mesh,a,b)
        f.wall(11.85,16.13,.99)
        if mesh.lod<2:
            ring(mesh,a,b,12.51,.14,.09,.79)
        if i%2==0:
            arch(f,0,12.95,15.24,.48)
        cornice(mesh,a,b,16.12,True)
        # The scan has a low, softly pitched octagonal cap.
        for r1,r2,y,t in [(4.74,2.23,16.2,17.96),(2.23,.31,17.96,18.69)]:
            u,v = outline(r1,i),outline(r2,i)
            roof(mesh,u,outline(r1,i+1),outline(r2,i+1),v,y,t)
            ridge(mesh,point(u,y),point(v,t),.082)
    f = Facade(mesh,(-.4,.04),(.4,.04))
    f.block(0,18.69,.64,.18,.27,.64,.57)
    f.block(0,19.33,.135,1.17,.04,.16,.081)
    f.block(0,19.57,.89,.13,.047,.17,.088)


def footing(mesh):
    for turn in range(4):
        # Continuous skirt below both the valley floor and the preview hill.
        for d,w in [(7.01,8.63),(7.75,1.26)] if turn%2==0 else [(8.63,7.01),(9.47,1.26)]:
            a,b = rotate((-w,d),turn),rotate((w,d),turn)
            f = Facade(mesh,a,b)
            f.wall(-.32,.58,.80)
            h = (.58 if turn%2==0 else .575) if w>2 else .588
            depth = 1.95 if turn%2==0 else 1.0
            mesh.face([point(a,h),point(b,h),point(b-f.n[::2]*depth,h),
                       point(a-f.n[::2]*depth,h)],.69)
            if mesh.lod<2:
                ring(mesh,a,b,.48,.13,.083,.72)
                ring(mesh,a,b,.16,.19,.145,.53)
            if w<2:
                for sign in (-1,1):
                    e = rotate((w*sign,d),turn)
                    v = rotate(((w+1.92)*sign,d-1.23),turn)
                    if sign<0: e,v=v,e
                    g = Facade(mesh,e,v)
                    g.wall(-.32,.58,.8)
                    mesh.face([point(e,.581),point(v,.581),point(rotate((0,d-1.5),turn),.581)],.68)


def build(folder):
    meta=json.loads((ROOT/'source_metadata.json').read_text())
    credit = dict(author=meta['creator'],source=meta['source_url'],license=meta['license_url'],
                  changes='Measured exterior rebuilt with coursed stone, tiled roofs and interpretive reliefs')
    for lod,name in enumerate(['near','mid','far']):
        mesh = Mesh(lod)
        footing(mesh)
        for side in (1,-1):
            for turn in (0,2):
                flank(mesh,turn,side)
        for turn in range(4):
            apse(mesh,turn)
        drum(mesh)
        mesh.save(folder/(name+'.gltf'),credit)


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--mesh-only',action='store_true')
    args=parser.parse_args()
    build(ROOT)
    if not args.mesh_only:
        material.bake(ROOT/'living_fresco.webp')

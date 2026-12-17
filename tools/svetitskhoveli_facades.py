"""Rebuild the two aisle elevations and crossing in the shared cathedral LODs.

Run with Python 3, NumPy and Pillow. Pass the original asset directory from
517ebe5d3c06468e2c6cd39ea3f98a932be5ca63 as the only argument. The checked-in
output doesn't need the source scan, a texture baker or scripts at runtime.
"""
import hashlib
import json
import sys
from math import cos, sin, pi
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DEST = Path(__file__).resolve().parents[1] / "assets/environments/svetitskhoveli"
SIZE = 2464
SCALE = 26  # texels per metre in two padded elevation slots
# Measured corners at the sanctuary and the west aisle, then transept limits.
SIDES = {
    -1: (-22.702, -14.75, 20.0212, -12.14688, -8.04, 6.88),
    1: (-24.039, 10.96, 18.9388, 12.45312, -8.68, 6.35),
}


def arch(x, foot, spring, r, steps):
    return [(x-r, foot)] + [
        (x-r*cos(a), spring+r*sin(a)) for a in np.linspace(0, pi, steps+1)
    ] + [(x+r, foot)]


def door(side):
    _, _, end, _, _, start = SIDES[side]
    return start+.08+(end-start-.20)/6


def features(side):
    """Single source of truth for the carved relief and its flat distance bake."""
    a, _, b, _, l, r = SIDES[side]
    center = (l+r)/2
    for start, end in [(a+.22, l-.08), (r+.08, b-.12)]:
        span = (end-start)/3
        for i in range(3):
            x = start + span*(i+.5)
            yield "arcade", x, 1.92, 10.28, span/2-.30
            yield "light", x, 8.54, 10.49, .265
    yield "great", center, 1.92, 19.85, 3.18
    for sign in (-1, 1):
        x = center+sign*5.35
        yield "arcade", x, 1.92, 13.75, 1.52
        yield "light", x, 10.22, 12.83, .29
        yield "light", center+sign*1.57, 7.68, 10.10, .32
    yield "lancet", center, 12.87, 18.04, .51
    yield "portal", door(side), 1.15, 4.40, 1.39


def pixels(x, y):
    return ((x+25.3)*SCALE, 872-y*SCALE)


def bake(atlas, side):
    """Bake contact shade, arch stones, carved bands and insets into the old scan slots."""
    width, height = SIZE//2, 918
    j, i = np.indices((height, width))
    # Mirror the existing dressed stone swatch at the edges, keeping course height.
    u = 1599 + abs((i+57*side) % 726-363)
    v = 1866 + abs((j+51) % 1144-572)
    stone = atlas[v, u].astype(np.float32)
    # Low-frequency pigments break symmetry across the two arms.
    grain = np.random.default_rng(503+side).integers(0,22,(16,22),dtype='uint8')
    pigment = Image.fromarray(grain).resize((width,height), Image.Resampling.BICUBIC)
    stone += (np.asarray(pigment,dtype=np.float32)[:,:,None]-11)*.42
    size = (width, height)
    shade = Image.new('L', size)
    detail = Image.new('L', size, 128)
    ink, ao = ImageDraw.Draw(detail), ImageDraw.Draw(shade)

    def line(points, tone, width, draw=ink):
        draw.line([pixels(*p) for p in points], tone, max(1, round(width*SCALE)), joint='curve')

    def box(x, y, w, h, tone):
        ink.rectangle((pixels(x-w/2, y+h/2), pixels(x+w/2, y-h/2)), tone)

    a, za, b, zb, l, r = SIDES[side]
    center = (l+r)/2
    for kind, x, foot, spring, radius in features(side):
        opening = kind in ('light', 'lancet')
        weight = dict(light=.20, lancet=.50, great=.53, arcade=.255, portal=.32)[kind]
        def path(offset):
            return arch(x, foot, spring, radius+offset, 64)

        line(path(-.065), 168, .32, ao)
        line(path(weight+.02), 98, .23, ao)
        line(path(weight/2), 89, weight+.105)
        line(path(weight/2), 148, weight+.018)
        line(path(weight/2), 134, weight-.044)
        line(path(.026), 106, .063)
        if weight > .3:
            line(path(weight-.115), 94, .056)
            line(path(weight-.085), 157, .045)
            # Small alternating incisions in the outer archivolt.
            for angle in np.linspace(.03, pi-.03, 49):
                x0, y0 = cos(angle), sin(angle)
                line([(x+x0*(radius+d), spring+y0*(radius+d))
                      for d in (.085, weight-.14)], 111, .04)
        if opening:
            ink.polygon([pixels(*p) for p in path(0)], 31)
            line(path(0), 54, .066)
            for h in np.arange(foot+.3, spring, .52):
                line([(x-radius, h), (x+radius, h)], 18, .045)
            box(x, foot-.10, 2*(radius+weight+.12), .18, 144)
            box(x, foot-.23, 2*(radius+weight+.12), .09, 83)
        else:
            for sign in (-1, 1):
                cx = x+sign*(radius+weight*.5)
                for h, w, val in [(-.18,.16,105),(-.08,.28,153),(.03,.28,103),(.12,.40,148)]:
                    box(cx, spring+h, weight+w, .10, val)
    # Closed side doors, iron furniture and two-leaf oak panels.
    x = door(side)
    box(x, 2.77, 2.46, 3.78, 86)
    box(x, 2.77, 2.34, 3.66, 146)
    box(x, 2.68, 1.94, 3.42, 21)
    for k in range(10):
        box(x-.801+k*.178, 2.69, .166, 3.24, 49+(k*7)%11)
    for sign in (-1,1):
        for y in (1.59, 3.77):
            box(x+sign*.59, y, .61, .115, 21)
        box(x+sign*.17, 2.56, .11, .23, 17)
    for h in (1.59, 3.77):
        for sign in (-1,1):
            for offset in (.34,.67,.78):
                box(x+sign*offset,h,.066,.066,93)
    # Stone cross with flared ends and a rosette under the transept ridge.
    for dx, dy, w, h in [(0,0,.32,2.63),(0,.21,1.98,.32),(0,1.22,.57,.24),
                         (0,-1.22,.57,.24),(-.88,.21,.24,.56),(.88,.21,.24,.56)]:
        box(center+dx, 24.82+dy, w+.14, h+.14, 76)
        box(center+dx, 24.86+dy, w, h, 159)
    for radius in (.94,.83,.72):
        line([(center+radius*cos(t),11.69+radius*sin(t))
              for t in np.linspace(0, 2*pi, 75)], 89, .052)
    for t in np.linspace(0, 2*pi, 12, endpoint=False):
        line([(center+d*cos(t),11.69+d*sin(t)) for d in (.11,.70)], 100, .081)
    for left, right, y in [(a,l,13.85),(r,b,13.50)]:
        line([(left,y-.22),(right,y-.22)], 226, .52, ao)
        line([(left,y-.19),(right,y-.19)], 80, .13)
    line([(l,23.03),(center,28.42),(r,23.03)], 215, .82, ao)
    for x in [l,r]:
        line([(x,1.2),(x,14.0)], 120, .55, ao)
    for left,right in [(a,door(side)-1.21),(door(side)+1.21,b)]:
        line([(left,1.86),(right,1.86)],102,.062)
    # Keep the underside darker without baking a fixed sun direction.
    contact = np.asarray(shade.filter(ImageFilter.GaussianBlur(4.4)), np.float32)
    pigment = np.asarray(detail, np.float32)
    factor = (pigment/128) * (1-contact/510)
    factor *= 1-.12*np.clip((j-770)/74, 0, 1)
    result = stone*factor[:,:,None]
    start = 0 if side == 1 else width
    atlas[:height, start:start+width] = np.clip(result,0,255).astype('uint8')


class Mesh:
    def __init__(self, folder, level):
        self.level = level
        doc = json.loads((folder/'historical_lods.gltf').read_text())
        raw = (folder/'historical_lods.bin').read_bytes()
        if hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest() != '7e2235de7be899f191fd80c7ae5eb05ec2627a8c':
            raise ValueError("Expected the original 517ebe5 cathedral buffer")
        def read(index):
            view = doc['bufferViews'][4*level+index]
            dtype = np.dtype('<u2' if index == 3 else '<f4')
            return np.frombuffer(raw, dtype, view['byteLength']//dtype.itemsize,
                                 view['byteOffset']).reshape(-1, 2 if index == 2 else 3)
        points, normals, uv, faces = map(read, range(4))
        # Retain the authored entrance, drum, clerestories, sanctuary and carvings.
        # Discard the decimated scan, apron, side returns and old plinths.
        faces = faces[(11479,3342,1044)[level]:]
        skip = 512 if level == 2 else 0
        keep = np.concatenate([faces[:503], faces[587:1833-skip],
                               faces[1837-skip:2007-skip], faces[2011-skip:2015-skip],
                               faces[2019-skip:2128-skip], faces[2160-skip:2188-skip],
                               faces[2452-skip:]])
        ids, inv = np.unique(keep, return_inverse=True)
        self.vertices = np.column_stack((points[ids], normals[ids], uv[ids])).tolist()
        self.indices = inv.reshape(-1,3).tolist()
        assert uv[ids,1].min() > 918/SIZE
        self.cache = {}

    def face(self, points, facing, uv=None, tile=False):
        p = np.asarray(points)
        n = np.cross(p[1]-p[0], p[2]-p[0]).astype(float)
        n /= np.linalg.norm(n)
        flip = np.dot(n, facing) < 0
        if flip:
            n = -n
        n = n.round(6)
        if uv is None:
            # Reserve the elevation projections for front faces. Returns, soffits
            # and tile slopes use the padded, metre-scaled material swatches.
            axes = ((2,1),(0,2),(0,1))[np.argmax(abs(n))]
            xy = p[:,axes]
            span = np.ptp(xy,axis=0)
            uv = ([.895,.875] if tile else [.724,.874]) + (
                xy-xy.min(0)-span/2)*np.minimum([.14,.21]/np.maximum(span,.01),.0105)*[1,-1]
        ids = []
        for pos, tex in zip(p, uv):
            v = (*pos, *n, *tex)
            if v not in self.cache:
                self.cache[v] = len(self.vertices)
                self.vertices.append(v)
            ids.append(self.cache[v])
        if flip:
            ids.reverse()
        for i in range(1,len(ids)-1):
            self.indices.append([ids[0],ids[i],ids[i+1]])

    def arrays(self):
        v = np.asarray(self.vertices, '<f4')
        assert np.isfinite(v).all() and len(v)<65536
        assert v[:,6:].min() >= 0 and v[:,6:].max() <= 1
        return v[:,:3], v[:,3:6], v[:,6:], np.asarray(self.indices,'<u2')


def build_side(mesh, side):
    a, za, b, zb, l, r = SIDES[side]
    center = (l+r)/2
    front = (0,0,side)
    near, far = mesh.level == 0, mesh.level == 2

    def z(x):
        return za+(zb-za)*(x-a)/(b-a)

    def pt(x,y,d=0):
        return (x,y,z(x)+side*d)

    def panel(points, d=0):
        uv = [((u+(0 if side==1 else SIZE/2))/SIZE,v/SIZE)
              for u,v in (pixels(x,y) for x,y in points)]
        mesh.face([pt(x,y,d) for x,y in points], front, uv)

    def strip(x0,x1,y0,y1,d,height, depth=0):
        # Dressed course with a real top and soffit, including the sloping rakes.
        panel([(x0,y0),(x1,y1),(x1,y1+height),(x0,y0+height)], d)
        for h,sign in [(0,-1),(height,1)]:
            mesh.face([pt(x0,y0+h,depth),pt(x1,y1+h,depth),
                       pt(x1,y1+h,d),pt(x0,y0+h,d)], (0,sign,0))
        for x,y,sign in [(x0,y0,-1),(x1,y1,1)]:
            mesh.face([pt(x,y,depth),pt(x,y,d),pt(x,y+height,d),
                       pt(x,y+height,depth)], (sign,0,0))

    # Continuous elevations from below courtyard grade up to the eaves.
    panel([(a,.85),(b,.85),(b,13.54),(a,13.54)])
    panel([(a,13.54),(l,13.54),(l,13.98),(a,14.10 if side<0 else 13.91)])
    panel([(r,13.54),(b,13.54),(b,13.62),(r,13.79)])
    for x0,x1 in [(a,door(side)-1.21),(door(side)+1.21,b)]:
        strip(x0,x1,.90,.90,.36,.62)
        strip(x0,x1,1.52,1.52,.25,.37)
        if near:
            strip(x0,x1,1.82,1.82,.30,.098)
    ridge = 28.56
    panel([(l,13.54),(r,13.54),(r,23.22),(l,23.22)])
    panel([(l,23.22),(r,23.22),(center,ridge)])
    for x,sign in [(l,-1),(r,1)]:
        # Wall returns enclose the full crossing. The tile slopes overlap inside
        # the nave so no view through the roof is possible from the courtyard.
        mesh.face([pt(x,13.45),pt(x,23.24),(x,23.24,-1.3),(x,13.45,-1.3)], (sign,0,0))
        strip(x,center,22.82,28.18,.21,.25)
        if not far:
            strip(x,center,22.64,28.00,.13,.16)
        peak = pt(center,ridge+.18,.35)
        eave = pt(x+sign*.23,23.24,.35)
        back = (eave[0],23.24,-1.30)
        top = (center,ridge+.18,-1.30)
        uv = [(.823,.89),(.823,.96),(.963,.96),(.963,.89)]
        mesh.face([peak,eave,back,top], (0,1,0), uv)
        mesh.face([eave,back,(back[0],22.94,back[2]),(eave[0],22.94,eave[2])],(sign,0,0))
        mesh.face([peak,eave,pt(x,22.99,.34),pt(center,ridge-.07,.34)],front)
        mesh.face([pt(x,22.99,.34),pt(center,ridge-.07,.34),
                   pt(center,ridge-.07,-.05),pt(x,22.99,-.05)],(0,-1,0))

    for x0,x1,h0,h1,inner0,inner1 in [
        (a,l,14.12,13.98,-9.56 if side<0 else 4.60,-8.31 if side<0 else 5.80),
        (r,b,13.79,13.62,-6.55 if side<0 else 5.71,-5.81 if side<0 else 6.11),
    ]:
        if side>0 and x0==a:
            h0=13.91
        # Extend underneath the clerestory face and across its end seams.
        outer0, outer1 = pt(x0,h0,.37),pt(x1,h1,.37)
        # Follow the angled eastern gable. A straight end cap cuts across its lights.
        back_x = -23.34-.052*(inner0+2.48)-.08 if x0==a else x0-.31
        back0 = (back_x,17.65,inner0-side*.42)
        back1 = (x1+.31,17.65,inner1-side*.42)
        mesh.face([outer0,outer1,back1,back0],(0,1,0),tile=True)
        strip(x0,x1,h0-.32,h1-.32,.37,.32)
        if not far:
            strip(x0,x1,h0-.49,h1-.49,.22,.17)
        # End flashing, from the aisle rake to the adjacent gable.
        for end,back,sign in [(outer0,back0,-1),(outer1,back1,1)]:
            x,y,_ = end
            edge = (x,y-.27,end[2])
            lip = (back[0],back[1]-.27,back[2])
            mesh.face([end,back,lip,edge],(sign,0,0))
            mesh.face([edge,lip,(lip[0]-sign*.35,lip[1],lip[2]),pt(x-sign*.35,y-.27,.37)],(0,-1,0))
        # Underlap at the base of the upper arcade.
        mesh.face([back0,back1,(x1,15.88,inner1),(x0,15.88,inner0)],front)

    for kind,x,foot,spring,radius in features(side):
        if far and kind not in ('great','portal'):
            continue
        width = dict(light=.20,lancet=.50,great=.53,arcade=.255,portal=.32)[kind]
        steps = (16,8,6)[mesh.level] if radius>1 else (8,4,4)[mesh.level]
        depth = dict(light=.135,lancet=.27,great=.36,arcade=.195,portal=.44)[kind]
        def molding(lo,hi,d,base):
            outer = arch(x,foot,spring,radius+hi,steps)
            inner = arch(x,foot,spring,radius+lo,steps)
            for k in range(len(inner)-1):
                panel([inner[k],inner[k+1],outer[k+1],outer[k]],d)
                for path,sign in ((inner,-1),(outer,1)):
                    u,v = path[k:k+2]
                    normal = (sign*(u[0]+v[0]-2*x),sign*max(0,u[1]+v[1]-2*spring),0)
                    mesh.face([pt(*u,base),pt(*v,base),pt(*v,d),pt(*u,d)],normal)
        molding(0,width,depth,0)
        if near and width>.23:
            molding(width*.48,width*.79,depth+.073,depth)
        if kind in ('light','lancet'):
            strip(x-radius-width-.105,x+radius+width+.105,foot-.20,foot-.20,depth+.065,.19)
        elif not far:
            for sign in (-1,1):
                cx = x+sign*(radius+width/2)
                half = width/2+.165
                strip(cx-half,cx+half,spring-.12,spring-.12,depth+.14,.23)
                if near and kind!="portal":
                    strip(cx-half,cx+half,1.92,1.92,depth+.10,.29)
    if not far:
        x = door(side)
        strip(x-1.22,x+1.22,4.33,4.33,.27,.26)
        for sign in (-1,1):
            cx = x+sign*1.085
            strip(cx-.12,cx+.12,1.20,1.20,.23,3.13)
        mesh.face([pt(x-1.32,1.03,.60),pt(x+1.32,1.03,.60),
                   pt(x+1.32,1.41,.60),pt(x-1.32,1.41,.60)],front)
        mesh.face([pt(x-1.32,1.41),pt(x+1.32,1.41),
                   pt(x+1.32,1.41,.60),pt(x-1.32,1.41,.60)],(0,1,0))
        strip(center-.16,center+.16,23.56,23.56,.15,2.61)
        for sign in (-1,1):
            dx = sign*.16
            strip(center+dx,center+sign*.98,24.91,24.91,.15,.32)


# East wing and gable lights use the existing sanctuary projection, which has
# a different texel scale. Both the bake and stone reveals use these coordinates.
WINGS = [(-12.04,2.03,-12.12,4.66,6.71),(7.63,2.46,8.10,4.40,6.97)]
GABLE = [(-3.84,23.85),(-2.48,24.46),(-1.12,23.85)]


def bake_sanctuary(atlas):
    # Redress the flanks where the projected apertures had drifted off-axis.
    # Leave the original carved conch, deep niche backs and red frame in place.
    scale = SIZE*.00704449
    def uv(z,y):
        return (SIZE*(.37257672+.00704305*z)-630, SIZE*.73832639-scale*y-1290)
    area = atlas[1290:1818,630:1130]
    mask = Image.new('L',(500,528))
    forms = ImageDraw.Draw(mask)
    for left,right,low,high in [(-15.2,-9.56,.9,17.55),(4.57,11.4,.9,17.55),
                                (-9.56,4.6,21.83,28.92)]:
        forms.rectangle([uv(left,high),uv(right,low)],255)
    j,i = np.indices((528,500))
    ashlar = atlas[1866+abs((j+70)%1140-570),1600+abs((i+126)%720-360)]
    mix = np.asarray(mask.filter(ImageFilter.GaussianBlur(2)), np.float32)[:,:,None]/255
    area[:] = area*(1-mix)+ashlar*mix*.99
    light = Image.new('L',mask.size,128)
    shadow = Image.new('L',mask.size)
    ink,ao = ImageDraw.Draw(light),ImageDraw.Draw(shadow)

    def arc(z,foot,spring,r,w,window):
        def outline(d):
            return [uv(*p) for p in arch(z,foot,spring,r+d,42)]
        ao.line(outline(w*.5),190,round(scale*(w+.37)),joint='curve')
        ink.line(outline(w*.5),98,round(scale*w)+2,joint='curve')
        ink.line(outline(w*.5),153,round(scale*w),joint='curve')
        if window:
            ink.polygon(outline(0),29)
            for y in np.arange(foot+.34,spring,.51):
                ink.line([uv(z-r,y),uv(z+r,y)],16,1)
            ink.line([uv(z-r-w-.1,foot-.18),uv(z+r+w+.1,foot-.18)],84,2)
    for z,r,slit,base,spring in WINGS:
        arc(z,2.14,9.04,r,.28,False)
        arc(slit,base,spring,.30,.20,True)
        arc(slit,12.22,13.62,.26,.18,True)
    for z,h in GABLE:
        arc(z,22.46,h,.20,.13,True)
    for a,b,c in [((-14.75,13.80),(-9.56,17.2),(-9.56,23.10)),
                  ((10.96,13.60),(4.60,17.2),(4.60,23.10)),
                  ((-9.56,23.10),(-2.48,28.3),(4.6,23.10))]:
        ao.line([uv(*v) for v in (a,b,c)],165,8)
    occlusion = np.asarray(shadow.filter(ImageFilter.GaussianBlur(3.3)),np.float32)
    gain = np.asarray(light,np.float32)/128*(1-occlusion/520)
    area[:] = np.clip(area*gain[:,:,None],0,255).astype('uint8')


def sanctuary(mesh):
    """Carry the eastern niche mouldings across the outer bays, in the scan's skewed plane."""
    front = (-1,0,0)
    def point(z,y,d=0):
        return (-23.34-.052*(z+2.48)-d,y,z)

    def relief(points,d,base=0):
        mesh.face([point(*p,d) for p in points], front)
        for p,q in zip(points,points[1:]+points[:1]):
            mesh.face([point(*p,base),point(*q,base),point(*q,d),point(*p,d)],
                      (0,p[0]-q[0],q[1]-p[1]))

    def ledge(a,b,y,h,d):
        relief([(a,y),(b,y),(b,y+h),(a,y+h)],d)

    def surround(z,bottom,spring,r,w,d):
        inner = arch(z,bottom,spring,r,(14,8,6)[mesh.level])
        outer = arch(z,bottom,spring,r+w,(14,8,6)[mesh.level])
        for i in range(len(inner)-1):
            mesh.face([point(*p,d) for p in (inner[i],inner[i+1],outer[i+1],outer[i])],front)
            for path,sign in [(inner,-1),(outer,1)]:
                p,q = path[i:i+2]
                normal = (0,sign*max(p[1]+q[1]-2*spring,0),sign*(p[0]+q[0]-2*z))
                mesh.face([point(*p),point(*q),point(*q,d),point(*p,d)],normal)
        ledge(z-r-w-.09,z+r+w+.09,bottom-.16,.16,d+.055)

    for a,b,h,k in [(-14.75,-9.56,14.06,17.51),(4.6,10.96,17.51,13.89),
                    (-9.56,-2.48,23.42,28.56),(-2.48,4.6,28.56,23.42)]:
        relief([(a,h-.32),(b,k-.32),(b,k),(a,h)],.21)
    for z,r,light,base,spring in WINGS:
        surround(z,2.14,9.04,r,.28,.205)
        if mesh.level<2:
            for sign in (-1,1):
                x = z+sign*(r+.14)
                ledge(x-.29,x+.29,8.87,.23,.30)
                ledge(x-.265,x+.265,2.11,.33,.265)
            surround(light,base,spring,.30,.20,.18)
            if mesh.level==0:
                surround(light,12.22,13.62,.26,.18,.15)
            ledge(light-.74,light+.74,base-.32,.16,.20)
    if mesh.level<2:
        # Lintel courses carry the tall red surround and the original fan carving.
        ledge(-4.46,-.90,12.87,.18,.20)
        ledge(-4.20,-1.16,6.73,.14,.195)
        ledge(-4.55,-.41,22.06,.21,.17)
        if mesh.level==0:
            for z,h in GABLE:
                surround(z,22.46,h,.20,.13,.125)
        for z in (-4.12,-1.24):
            ledge(z-.11,z+.11,6.35,.36,.18)


def write_model(meshes):
    doc = dict(asset=dict(version="2.0",generator="TMR cathedral elevations"), scene=0,
               scenes=[dict(nodes=[0,1,2])],nodes=[],meshes=[],accessors=[],bufferViews=[])
    data = bytearray()
    for i,mesh in enumerate(meshes):
        name = ['LODNear','LODMid','LODFar'][i]
        doc['nodes'].append(dict(name=name,mesh=i))
        attrs = dict(POSITION=i*4,NORMAL=i*4+1,TEXCOORD_0=i*4+2)
        doc['meshes'].append(dict(name=name,primitives=[dict(attributes=attrs,indices=i*4+3)]))
        for k,arr in enumerate(mesh.arrays()):
            index = k==3
            data.extend(bytes(-len(data)%4))
            doc['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=arr.nbytes,
                                           target=34963 if index else 34962))
            data.extend(arr.tobytes())
            acc = dict(bufferView=i*4+k,componentType=5123 if index else 5126,
                       count=arr.size if index else len(arr),type=['VEC3','VEC3','VEC2','SCALAR'][k])
            if k==0:
                acc.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
            doc['accessors'].append(acc)
        print(name, len(mesh.vertices), 'vertices,',len(mesh.indices),'triangles')
        assert len(mesh.indices)<=(40000,12000,4000)[i]
    doc['buffers'] = [dict(byteLength=len(data),uri="historical_lods.bin")]
    (DEST/'historical_lods.bin').write_bytes(data)
    (DEST/'historical_lods.gltf').write_text(json.dumps(doc,separators=(',',':'))+'\n')


if __name__ == '__main__':
    folder = Path(sys.argv[1])
    models = [Mesh(folder,level) for level in range(3)]
    texture = np.array(Image.open(folder/'living_fresco.webp').convert('RGB'))
    for side in SIDES:
        bake(texture,side)
        for model in models:
            build_side(model,side)
    bake_sanctuary(texture)
    for model in models:
        sanctuary(model)
    write_model(models)
    Image.fromarray(texture).save(DEST/'living_fresco.webp',quality=94,method=6)

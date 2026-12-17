"""Wall chapel in cathedral-local metres. Reuse the Living Fresco atlas throughout."""
from math import cos, sin, pi
import numpy as np

# UV rectangles inside the padded masonry, clay, deep recess and timber swatches.
STONE = (.652, .762, .795, .984)
CLAY = (.824, .765, .965, .985)
DARK = (.352, .887, .364, .914)
WOOD = (.238, .943, .314, .984)
IRON = (.354, .893, .363, .914)
OCHRE = (.346, .657, .348, .681)


def build_chapel(mesh, bay, along):
    """X faces the street, Z runs along the curtain. Bake the placement into the OBJ."""
    x, z = bay['center']
    origin = np.array([x, 0, z])
    a, b = along
    basis = np.array([[b, 0, -a], [0, 1, 0], [a, 0, b]])
    end, side, eaves = bay['depth']/2, bay['outer']/2, bay['top']
    up = np.array([0, 1, 0])
    east = np.array([1, 0, 0])
    north = np.array([0, 0, 1])

    def face(points, normal, swatch=STONE):
        points = np.array(points)
        # Continuous coursing on adjacent faces, including the gables.
        axis = np.argmax(np.abs(normal))
        uv = points[:, [(2 if axis == 0 else 0), (2 if axis == 1 else 1)]].copy()
        if swatch == STONE:
            uv = [0.724, 0.98] + (uv - [0, 0 if axis != 1 else 7])*[.0105, -.0105]
        else:
            u, v, r, t = swatch
            uv = (uv - uv.min(0)) / np.maximum(np.ptp(uv, axis=0), .001)
            uv = [u, t] + uv*[r-u, v-t]
        mesh.poly(origin + points @ basis, uv, np.array(normal) @ basis)

    def block(x, z, length, width, low, high, material=STONE):
        c = np.array([x, 0, z])
        for direction, radius, across, half in [(east,length/2,north,width/2),
                                                 (north,width/2,east,length/2),
                                                 (up,(high-low)/2,east,length/2)]:
            for sign in (-1, 1):
                mid = c + up*((low+high)/2) + sign*direction*radius
                u = across*half
                v = north*width/2 if direction is up else up*(high-low)/2
                face([mid-u-v, mid+u-v, mid+u+v, mid-u+v], sign*direction, material)

    def opening(center, normal, tangent, r, bottom, spring, trim, material=DARK):
        # A continuous recessed panel, splayed jambs and a proud arch surround.
        def arch(radius, depth):
            foot = center + normal*depth
            return ([foot + up*bottom - tangent*radius] +
                    [foot + up*(spring + radius*sin(t)) - tangent*radius*cos(t)
                     for t in np.linspace(0, pi, 11)] +
                    [foot + up*bottom + tangent*radius])
        inner = arch(r, .018)
        lip = arch(r+.095, .14)
        outer = arch(r+trim, .14)
        back = arch(r+trim, 0)
        face(inner, normal, material)
        for i in range(len(inner)-1):
            for ring, rim, mat in [(inner,lip,WOOD), (lip,outer,STONE), (outer,back,STONE)]:
                segment = [ring[i], ring[i+1], rim[i+1], rim[i]]
                desired = normal
                if rim is back:
                    desired = (outer[i]+outer[i+1])/2 - center - up*spring
                face(segment, desired, mat)

    # A compact hall with a broad stone plinth, stepped eaves and narrow side lights.
    block(0, 0, end*2, side*2, -.16, eaves)
    for extra, low, high in [(.21,-.1,.44), (.115,.44,.65), (.08,6.98,7.13),
                              (.14,7.6,7.86), (.26,7.86,8.04)]:
        block(0, 0, 2*(end+extra), 2*(side+extra), low, high)
    for s in [-1, 1]:
        front = s*end*east
        for j in [-1, 1]:
            block(s*(end-.22), j*(side-.23), .62,.65,.62,7.6)
            opening(front + north*j*2.91, s*east, north, .32, 2.36, 5.25, .24)
            block(s*(end+.09), j*2.91, .22, 1.35, 2.22, 2.39)
            opening(s*side*north + east*j*3.55, s*north, east, .32, 3.12, 5.47, .24)
        if s < 0:
            opening(front, -east, north, 1.02, .48, 2.65, .37, WOOD)
            block(-end-.04, 0, .06,.055,.53,3.65,IRON)
            for j in [-1, 1]:
                block(-end-.077, j*.16, .09,.11,1.49,1.72,IRON)
            for y in [1.08,2.42]:
                block(-end-.06, 0,.045,1.92,y,y+.086,IRON)
            for i in range(3):
                block(-end-.25, 0, 1.78-.48*i, 3.4-.25*i, -.06, .18*(i+1))
        else:
            opening(front, east, north, .47, 1.58, 4.28, .34)
            block(end+.08, 0, .27, 1.89, 1.41, 1.61)
        # Stone cross in relief with slightly flared ends.
        for z, w, lo, hi in [(0,.29,5.26,7.53), (0,1.54,6.42,6.73),
                              (0,.48,5.22,5.45), (0,.48,7.39,7.6),
                              (-.77,.2,6.33,6.81), (.77,.2,6.33,6.81)]:
            block(s*(end+.16), z, .33, w, lo, hi, OCHRE)
        face([front-north*side+up*8, front+north*side+up*8, front+up*10.9], s*east)
        opening(front, s*east, north, .24, 8.37, 9.41, .20)
        # Tiled slopes with a stone fascia returning under the overhang.
        half = east*(end+.36)
        ridge, lip = up*11.14, s*north*(side+.37)+up*8.1
        roof = [ridge-half, ridge+half, lip+half, lip-half]
        face(roof, up+s*north*.6, CLAY)
        under = np.array(roof)-up*.17
        face(under, -up)
        for i, direction in [(1,east),(2,s*north),(3,-east)]:
            j = (i+1)%4
            face([roof[i],roof[j],under[j],under[i]],direction)

    # Open octagonal bell chamber. Each bay spans two shared corner piers.
    def radial(angle):
        return east*cos(angle)+north*sin(angle)

    def drum(r0, y0, r1, y1, material=STONE):
        for j in range(8):
            n = radial(j*pi/4)
            a, b = radial((j-.5)*pi/4), radial((j+.5)*pi/4)
            face([a*r0+up*y0, b*r0+up*y0, b*r1+up*y1, a*r1+up*y1], n, material)

    drum(3.5,8.52,3.5,11.24)
    drum(3.5,11.24,3.76,11.48)
    drum(3.76,11.48,3.76,11.7)
    for h, sign in [(11.7,1),(15.89,-1)]:
        face([radial((i+.5)*pi/4)*3.76+up*h for i in range(8)], sign*up)
    for j in range(8):
        n, d = radial(j*pi/4), radial((j+2)*pi/4)

        def point(u, h, r):
            return n*r + d*u + up*h

        def edge(u, h, radius):
            return point(u*radius*np.tan(pi/8), h, radius)

        for r, sign in [(3.30,1),(2.72,-1)]:
            for s in [-1,1]:
                face([edge(s,11.7,r),point(s*.87,11.7,r),
                      point(s*.87,15.89,r),edge(s,15.89,r)], n*sign)
        curve = [(.87,11.7)] + [(.87*cos(t),14.58+.87*sin(t))
                                 for t in np.linspace(0,pi,11)] + [(-.87,11.7)]
        for i, ((a,y),(b,h)) in enumerate(zip(curve,curve[1:])):
            face([point(a,y,r) for r in (2.72,3.30)] + [point(b,h,r) for r in (3.30,2.72)],
                 -d*(a+b)-up*max(0,y+h-29.16))
            if 0 < i < len(curve)-2:
                for r, sign in [(3.30,1),(2.72,-1)]:
                    face([point(a,y,r),point(b,h,r),point(b,15.89,r),point(a,15.89,r)], n*sign)
    for r, y, t, h in [(3.76,15.85,3.94,16.03),(3.94,16.03,3.94,16.21),
                         (3.94,16.21,4.14,16.35)]:
        drum(r,y,t,h)
    drum(4.14,16.35,.12,20.25,CLAY)
    # Suspended dark bell and the small metal roof cross.
    for r,y,t,h in [(1.13,12.35,1.13,12.51),(1.13,12.51,.76,12.92),
                     (.76,12.92,.56,14.04),(.56,14.04,.17,14.30),(.17,14.30,.17,15.9)]:
        drum(r,y,t,h,IRON)
    face([radial((i+.5)*pi/4)*1.13+up*12.35 for i in range(8)], -up, DARK)
    block(0,0,.16,.16,20.18,21.88,IRON)
    block(0,0,.16,1.12,21.17,21.31,IRON)

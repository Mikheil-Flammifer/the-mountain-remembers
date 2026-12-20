"""Architectural dressings for Jvari, authored in local facade coordinates."""
from math import sin, cos, pi
from mesh import WOOD, TRIM


def arc(x,y,r,n):
    return [(x+r*cos(i*pi/n),y+r*sin(i*pi/n)) for i in range(n+1)]


def band(f,x,y,r,w,d,tone,n,split=False):
    inner,outer = arc(x,y,r,n),arc(x,y,r+w,n)
    for i in range(n):
        f.plane([inner[i],outer[i],outer[i+1],inner[i+1]],d,
                tone*(.88+.12*((7*i)%5)/4 if split else 1))
    if f.mesh.lod==0:
        f.reveal(outer,d-.065,d,tone*.74)
        f.reveal(inner[::-1],d-.065,d,tone*.52)


def arch(f,x,base,apex,width,depth=0.,door=False):
    lod = f.mesh.lod
    r = width*.5
    h = apex-r
    n = [12,7,4][lod]
    # Deep dark soffit, narrow reveal, cut stone cheeks and a drip hood.
    pts = [(x-r,base),(x+r,base)] + arc(x,h,r,n)
    f.plane(pts,depth+.012,.035)
    if lod==2:
        return
    w = .23 if door else .125
    if door:
        for i in range(10):
            f.block(x+(i-4.5)*width*.1,(base+h)*.5,width*.097,h-base,depth+.033,0,
                    .48 if i%2 else .57,WOOD)
        f.plane(arc(x,h,r,n),depth+.031,.42,WOOD)
        for i in [-1,1]:
            for z in [.25,.72]:
                f.block(x+i*r*.63,base+(h-base)*z,r*.68,.063,depth+.045,0,.065)
                if lod==0:
                    cy = base+(h-base)*z
                    for j in (0,.3,.54):
                        disc(f,x+i*r*(.36+j),cy,.017,depth+.052,.49,7)
                    f.plane([(x+i*r*k,cy+v) for k,v in [(.21,0),(.32,-.059),(.41,0),(.32,.059)]],
                            depth+.053,.082)
            if lod==0:
                u = x+i*.127
                f.block(u,base+1.06,.079,.16,depth+.064,.025,.19)
                disc(f,u,base+1.079,.026,depth+.083,.65)
                disc(f,u,base+1.022,.059,depth+.084,.32)
                disc(f,u,base+1.022,.041,depth+.087,.046)
        if lod==0:
            for i in range(9):
                q = (i+.5)*pi/9
                disc(f,x+.84*r*cos(q),h+.84*r*sin(q),.021,depth+.045,.37,7)
    elif lod==0 and width>.34:
        f.block(x,(base+h)*.5,.03,h-base,depth+.023,0,.14)
        f.block(x,base+.62*(h-base),width,.034,depth+.025,0,.13)
    f.block(x,base-.055,width+2*w+.12,.11,depth+.142,.16,.74)
    for side in (-1,1):
        f.block(x+side*(r+w/2),(h+base)/2,w,h-base,depth+.114,.123,.83)
        if lod==0:
            f.block(x+side*(r+.017),(h+base)/2,.038,h-base,depth+.13,.06,.57)
            f.block(x+side*(r+w/2),h-.047,w+.085,.093,depth+.166,.17,.96)
    band(f,x,h,r,w,depth+.115,.98,n,True)
    if lod==0:
        band(f,x,h,r+w,.05,depth+.155,.85,n)
        band(f,x,h,r+.018,.036,depth+.143,.66,n)


def disc(f,x,y,r,d,tone,n=12):
    f.plane([(x+r*cos(k*2*pi/n),y+r*sin(k*2*pi/n)) for k in range(n)],d,tone)


def medallion(f,x,y,r,d):
    # Flared cross carved in a circular surround.
    n = 10
    for i in range(2*n):
        a,b = i*pi/n,(i+1)*pi/n
        def pt(u,radius):
            return x+cos(u)*radius,y+sin(u)*radius
        f.plane([pt(a,.83*r),pt(a,r),pt(b,r),pt(b,.83*r)],d,.89)
    for k in range(4):
        a = k*pi*.5
        f.plane([(x+r*(u*cos(a)-v*sin(a)),y+r*(v*cos(a)+u*sin(a)))
                 for u,v in [(0,-.116),(.71,-.25),(.71,.25),(0,.116)]],d+.01,.98)


def relief(f,x,y,w,d,figures):
    # Low-relief silhouettes. No invented lettering.
    if f.mesh.lod!=0:
        return
    f.block(x,y,w,w*.86,d,.082,.64)
    for side in (-1,1):
        f.block(x+side*w*.48,y,w*.058,w*.93,d+.047,.07,.91)
        f.block(x,y+side*w*.43,w,.06,d+.052,.06,.89)
    if figures==0:
        medallion(f,x,y,w*.37,d+.046)
        return
    for i in range(figures):
        # Worn robes, folded hems and a raised offering under a beaded nimbus.
        u = x+(i-(figures-1)*.5)*w*.398
        h = w*(.89 if i==0 else .75)
        a = y-w*.348
        direction = -1 if i==1 else 1
        def carving(points,offset,light):
            f.plane([(u+direction*h*dx,a+h*dy) for dx,dy in points],d+offset,light)
        carving([(-.19,.01),(.18,.01),(.114,.41),(.078,.54),(-.069,.56),(-.12,.45)],.027,.81)
        carving([(-.19,.01),(-.107,.044),(.07,.51),(-.061,.548)],.031,.93)
        for j in range(4):
            k = j*.062-.088
            carving([(k,.035),(k+.036,.024),(.075,.38)],.038,.67 if j%2 else .98)
        disc(f,u,a+.646*h,.137*h,d+.042,.71,16)
        disc(f,u,a+.646*h,.118*h,d+.047,.97,16)
        disc(f,u,a+.646*h,.097*h,d+.050,.57)
        disc(f,u,a+.655*h,.061*h,d+.057,.94)
        carving([(-.055,.642),(.05,.64),(.041,.58),(.005,.545)],.062,.81)
        carving([(-.115,.46),(-.12,.356),(.148,.403),(.137,.471)],.069,.92)
        carving([(.106,.438),(.174,.46),(.18,.541),(.123,.505)],.077,.99)
        carving([(-.104,.372),(.116,.426),(.12,.442)],.08,.65)
    for side in (-1,1):
        for k in range(-3,4):
            disc(f,x+w*k*.115,y+side*w*.374,.018*w,d+.034,.89,7)


def threshold(f):
    if f.mesh.lod==2:
        arch(f,0,.58,3.61,1.68,door=True)
        return
    # Recess the doors behind two tiers of voussoirs.
    f.block(0,2.085,2.25,3.0,.041,.33,.63)
    arch(f,0,.605,3.29,1.49,.044,door=True)
    for side in (-1,1):
        f.block(side*1.18,1.78,.32,2.55,.32,.72,.86)
        for y in [.684,2.93]:
            f.block(side*1.18,y,.49,.22,.425,.73,.93)
        if f.mesh.lod==0:
            for dx in [-.09,.088]:
                f.block(side*1.18+dx,1.8,.045,2.1,.359,.055,.94)
            for i in range(13):
                y = .872+i*.154
                x = side*1.18
                f.plane([(x-.065,y),(x,y-.07),(x+.065,y),(x,y+.07)],.331,.62)
                disc(f,x,y,.036,.343,.95,8)
    band(f,0,3,1.02,.32,.32,.93,14,True)
    band(f,0,3,1.34,.09,.385,.92,14)
    if f.mesh.lod==0:
        f.reveal(arc(0,3,1.02,14),-.24,.32,.49)
        f.reveal(arc(0,3,1.34,14),-.43,.32,.71)
        f.plane(arc(0,3.0,1.02,14),.052,.67)
        medallion(f,0,3.69,.226,.126)
        for i in range(21):
            angle = (i+.5)*pi/21
            disc(f,1.226*cos(angle),3+1.226*sin(angle),.047,.325,.64)
            disc(f,1.226*cos(angle),3+1.226*sin(angle),.029,.338,.995)
        for i in range(4):
            f.block(0,.072+i*.143,2.96-.135*i,.15,1.19-.25*i,1.24-.25*i,.66+.073*i)

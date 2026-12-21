"""Bake six game meshes and a shared palette atlas. Requires NumPy, SciPy and Pillow."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, map_coordinates

OUT = Path(__file__).resolve().parents[1] / "assets/environments/minankari_stones"
SIZE = 512
# Counterclockwise plan in X,Z. Each shoulder has an individual height.
# Top profile is (width, depth, x shift, z shift, height, x grade, z grade).
FORMS = {
    "split_limestone": (
        [(1,.39, .34), (.46,.83,.31),(-.66,.92,.46),(-1,.5,.45),
         (-.95,-.67,.36),(-.58,-.86,.3),(.59,-.84,.27),(.99,-.45,.4)],
        (.55,.72,-.12,.03,.66,-.21,-.05), ("776355","d8b78c","f6e6c8"), .33),
    "river_cobble": (
        [(1,.03,.12),(.85,.57,.25),(.4,.91,.22),(-.39,.92,.24),(-.89,.51,.11),
         (-1,-.14,.23),(-.64,-.8,.15),(-.15,-.96,.19),(.55,-.76,.2),(.87,-.47,.24)],
        (.46,.43,.03,.04,.61,.04,.04), ("405658","9c9e8c","e0d4b4"), -.16),
    "shale_shelf": (
        [(1.15,.32,.38),(.58,.72,.31),(-.79,.84,.38),(-1.08,.31,.44),
         (-.99,-.61,.34),(-.31,-.77,.37),(.78,-.68,.32),(1.12,-.36,.27)],
        (.83,.77,.01,-.07,.57,-.05,.08), ("4a4c54","988379","e3bd91"), -.09),
    "honey_wedge": (
        [(1.07,.06,.16),(.65,.78,.21),(-.38,.96,.48),(-.94,.61,.44),
         (-.88,-.6,.43),(-.51,-.91,.29),(.46,-.83,.26),(.99,-.5,.19)],
        (.51,.43,-.27,.04,.74,-.29,.02), ("754439","cb8754","f5ce87"), .58),
    "lichen_block": (
        [(.92,.67,.42),(.27,.8,.36),(-.11,.68,.31),(-.65,.86,.41),(-.88,.41,.46),
         (-.93,-.62,.37),(-.32,-.94,.51),(.78,-.76,.46),(.94,-.25,.5)],
        (.63,.71,.1,.04,.72,.15,-.13), ("494d43","ad9e7c","e7d6ae"), -.42),
    "cleft_granite": (
        [(1,.06,.37),(.59,.9,.47),(.21,.96,.36),(.03,.66,.15),(-.28,.96,.46),
         (-.79,.68,.39),(-1,-.34,.3),(-.61,-.84,.36),(.39,-.94,.32),(.91,-.56,.4)],
        (.60,.65,.08,.05,.64,-.13,-.06), ("554550","947769","d8b692"), .16),
}


def unit(v):
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def build(name, spec, index):
    plan, cap, colors, slope = spec
    rng = np.random.default_rng(415 + index)
    n = len(plan)
    points = [[cap[2], cap[4] + .06, cap[3]]]
    uv = [[0, 0]]
    faces = []
    # Polar unwrap from crown to buried skirt. Keep a gutter for mipmaps.
    for ring, radius in enumerate((.43, .63, .79, .94)):
        for j, (x,z,h) in enumerate(plan):
            top = cap[4] + cap[5]*x + cap[6]*z + rng.uniform(-.071,.071)
            if name == "cleft_granite" and j == 3:
                top -= .24
            k = .85 if index == 1 else .94 + .063*np.sin(j*4+index)
            if ring == 0:
                vertex = [cap[0]*x+cap[2], top, cap[1]*z+cap[3]]
            elif ring == 1:
                vertex = [x*k, h, z*k]
            elif ring == 2:
                vertex = [x, rng.uniform(-.15,.025), z]
            else:
                vertex = [x*.76, -.74, z*.76]
            a = 2*np.pi*j/n
            uv.append([np.cos(a)*radius, np.sin(a)*radius])
            points.append(vertex)
            p, q = 1 + ring*n + j, 1 + ring*n + (j+1)%n
            if ring == 0:
                faces.append([0,q,p])
            else:
                faces.extend([[p-n,q-n,p],[p,q-n,q]])
    # The underside is normally buried, but steep banks can expose it.
    points.append([0,-.74,0])
    uv.append([0,0])
    for j in range(n):
        faces.append([4*n+1,1+3*n+j,1+3*n+(j+1)%n])
    points = np.array(points)
    # Match the old scatter height envelope even on the tilted caps.
    points[:,1] *= np.where(points[:,1] > 0, min(1, .775/points[:,1].max()), 1)
    uv = (np.array(uv)*.5+.5)*SIZE
    tri = points[faces]
    normals = unit(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]))
    assert (normals[:n,1] > 0).all() and (normals[-n:,1] < 0).all()
    adjacent = np.zeros_like(points)
    for f, normal in zip(faces,normals):
        adjacent[f] += normal
    adjacent = unit(adjacent)
    smooth = .84 if index==1 else .32
    lines = ["o " + name]
    for p in points:
        lines.append("v %.6f %.6f %.6f" % tuple(p))
    for u,v in uv/SIZE:
        lines.append("vt %.7f %.7f" % ((index%3+u)/3, 1-(index//3+v)/2))
    for i, face in enumerate(faces):
        for k in face:
            normal = unit(normals[i]*(1-smooth) + adjacent[k]*smooth)
            lines.append("vn %.5f %.5f %.5f" % tuple(normal))
        lines.append("f " + " ".join(f"{k+1}/{k+1}/{3*i+j+1}" for j,k in enumerate(face)))
    (OUT/(name+".obj")).write_text("\n".join(lines)+"\n")
    print(name, len(faces), "triangles")
    return bake(uv, faces[:7*n], tri, normals, adjacent, colors, slope, index, rng)


def bake(uv, faces, tri, normals, adjacent, colors, slope, index, rng):
    # Evaluate the material in object space across the UV triangles. Edge
    # highlights follow changes in the plane, not the triangulation.
    field = np.zeros((SIZE,SIZE,8))
    for i, face in enumerate(faces):
        coords = uv[face]
        x0,y0 = coords.min(0).astype(int)
        x1,y1 = coords.max(0).astype(int)+1
        y,x = np.mgrid[y0:y1,x0:x1]
        bary = np.stack([x+.5, y+.5, np.ones_like(x)],-1) @ np.linalg.inv(np.c_[coords, np.ones(3)])
        inside = bary.min(-1) >= -1e-6
        samples = bary[inside]
        normal = normals[i]
        h = np.clip(normal[1],0,1)
        data = field[y0:y1,x0:x1]
        data[inside] = np.c_[samples@tri[i], samples@adjacent[face,1],
                             np.full(len(samples),h), samples.min(1),
                             np.full(len(samples),rng.uniform(-1,1)), np.ones(len(samples))]
    valid = field[:,:,7] > 0
    x,y,z,up,plane,edge,facet,_ = field[valid].T
    base,mid,light = [np.array(list(bytes.fromhex(c)),float) for c in colors]
    grid = rng.normal(size=(48,48,48))
    def noise(freq, stretch=1):
        return map_coordinates(grid, (freq*x, freq*(y+slope*x+.17*z)*stretch, freq*z),
                               order=1,mode="grid-wrap")

    def clamp(t):
        return np.clip(t,0,1)

    def mix(a,b,t):
        return a+(b-a)*clamp(t)[:,None]

    broad = noise(2.6)
    blade = noise(8,3)
    fleck = noise(27,2)
    dust = noise(98)
    # Short directional strokes across the bedding, longer on the shale.
    strata = y+slope*x+.17*z+.045*broad+.015*blade+.004*fleck
    band = np.sin(strata*(48 if index==2 else 24))
    wash = broad*.117 + blade*.079 + fleck*.046 + dust*.022 + band*.054
    value = .21+.185*plane+.13*up+.255*y+.055*facet+wash
    value = .43*value+.57*np.round(value*7)/7
    pigment = mix(base,mid,value*1.78)
    pigment = mix(pigment,light,(value-.53)*2.1)
    # Follow the chipped shoulder and the natural bedding with broken strokes.
    rim = clamp(1-abs(up-.67)*9 + .48*blade+.32*fleck)
    pigment = mix(pigment, np.array([250,184,88]),rim*.51)
    fracture = clamp(1.13-abs(strata-.33)*39+.35*fleck)
    pigment = mix(pigment,base,fracture*.59)
    if index in (1,2,5):
        vein = clamp(1.15-abs(strata-.12)*23)
        if index==2:
            vein = np.maximum(vein,clamp(1.05-abs(band+.97)*6)*.65)
        pigment = mix(pigment,light,vein*(.54+.21*fleck))
    # Moss follows sheltered mineral patches, with a broken pearl margin.
    lichen = noise(4.6)+.42*noise(20)+.20*fleck+.12*dust-.23*plane
    limit = (.68,1.38,1.38,1.46,.21,1.05)[index]
    greens = mix(np.array([31,89,90]),np.array([175,186,132]),.39+.32*blade+.14*dust+.14*up)
    greens = mix(greens, np.array([223,209,151]),clamp(1-(lichen-limit)*8)*.6)
    pigment = mix(pigment,greens,.83*clamp((lichen-limit)*13))
    glint = clamp(1-edge*20+.46*blade+.23*dust)*clamp(plane-up+.25)
    pigment = mix(pigment,np.array([255,207,124]),glint*.88)
    pigment = mix(pigment,np.array([24,79,86]),clamp(.34-y)*.74)
    atlas = np.zeros((SIZE,SIZE,3),dtype=np.uint8)
    atlas[valid] = np.clip(pigment,0,255).astype(np.uint8)
    nearest = distance_transform_edt(~valid,return_distances=False,return_indices=True)
    return atlas[tuple(nearest)]


if __name__ == "__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    tiles = [build(name,spec,i) for i,(name,spec) in enumerate(FORMS.items())]
    pixels = np.vstack([np.hstack(tiles[:3]),np.hstack(tiles[3:])])
    Image.fromarray(pixels).save(OUT/"stones.webp",quality=91)

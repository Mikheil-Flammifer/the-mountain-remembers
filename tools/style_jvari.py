"""Offline Living Fresco color pass; never modifies geometry or UVs.

Usage: python style_jvari.py ORIGINAL_DIR OUTPUT_DIR
Dependencies: numpy, opencv-python, Pillow. ORIGINAL_DIR must contain the
original (ungraded) near/mid/far.gltf and albedo.webp from commit bdca571.
"""
import argparse, base64, hashlib, json
from pathlib import Path
import cv2
import numpy as np
from PIL import Image


def smoothstep(a, b, x):
    t = np.clip((x-a)/(b-a), 0.0, 1.0)
    return t*t*(3-2*t)


def rgb(hexstring):
    return np.array([int(hexstring[i:i+2], 16) for i in (0, 2, 4)], np.float32)


def srgb_to_linear(x):
    x = np.asarray(x, np.float32)/255.0
    return np.where(x <= .04045, x/12.92, ((x+.055)/1.055)**2.4)


def linear_to_srgb(x):
    x = np.clip(x, 0.0, 1.0)
    return 255.0*np.where(x <= .0031308, 12.92*x, 1.055*x**(1/2.4)-.055)


def read_mesh(path):
    j = json.loads(path.read_text())
    raw = bytearray(base64.b64decode(j['buffers'][0]['uri'].split(',')[1]))
    def accessor(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
        dtype = {5126:'<f4', 5121:'u1', 5123:'<u2', 5125:'<u4'}[a['componentType']]
        components = {'VEC2':2, 'VEC3':3, 'VEC4':4, 'SCALAR':1}[a['type']]
        return np.frombuffer(raw, dtype=dtype, count=a['count']*components,
            offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'], components)
    p = j['meshes'][0]['primitives'][0]
    attrs = p['attributes']
    return j, raw, accessor(attrs['POSITION']), accessor(attrs['NORMAL']), accessor(attrs['TEXCOORD_0']), accessor(attrs['COLOR_0']), accessor(p['indices']).reshape(-1,3)


def roof_hint(y, ny):
    # Roof slopes above the lower wall zone. This is a soft hint, not a
    # replacement of the real scan's geometry or a hard material segmentation.
    return smoothstep(5.8, 8.2, y)*smoothstep(.14, .58, ny)*(1-.7*smoothstep(.89,.99,ny))


def roof_atlas_mask(uv, pos, normal, indices, size):
    # Rasterize the UV triangles only where the actual building uses the atlas.
    # All constant white-patch fallback vertices are handled in the mesh pass.
    xy = np.rint(uv*(size-1)).astype(np.int32)
    hints = roof_hint(pos[:,1], np.abs(normal[:,1]))
    image = np.zeros((size,size), np.uint8)
    cover = np.zeros_like(image)
    for tri in indices:
        poly = xy[tri]
        if abs(cv2.contourArea(poly)) < .5:
            continue
        value = int(np.clip(hints[tri].mean()*255,0,255))
        cv2.fillConvexPoly(image, poly, value)
        cv2.fillConvexPoly(cover, poly, 255)
    # Extend over tiny UV padding gaps before softening, keeping islands stable.
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5))
    image = cv2.dilate(image, kernel)
    return cv2.GaussianBlur(image.astype(np.float32)/255, (0,0), 1.2)


def ramp(luma, colors):
    # Continuous, deliberately restrained ochre/umber values rather than
    # posterization bands or harsh outlines. Values are expressed in sRGB.
    stops = [0, 25, 54, 91, 133, 181, 224, 255]
    colors = np.array([rgb(c) for c in colors])
    return np.stack([np.interp(luma,stops,colors[:,i]) for i in range(3)],axis=-1).astype(np.float32)


def grade(src, roof):
    r,g,b = np.moveaxis(src,-1,0)
    luma = .2126*r+.7152*g+.0722*b
    # Warm clay vs yellow sandstone, retaining subdued olive lichen.
    red = smoothstep(4,25, (r-g)-.36*(g-b))
    leaf = smoothstep(1,20,g-r)*smoothstep(-2,18,g-b)
    clay = np.maximum(red*.91, roof*.91)*smoothstep(16,58,luma)
    moss = leaf*(1-clay)*.85
    stone = ramp(luma,['302B24','554739','80705A','AA967A','C9B28F','E0CBA6','EDDCB9','F5E7CD'])
    tile = ramp(luma,['30261F','4B3227','6D4835','8E593E','AC704D','C68C61','DDB080','ECD1A4'])
    olive = ramp(luma,['302D23','4F4931','69633F','87804B','A09B62','BDB782','D0CAA0','E8DFC1'])
    painted = stone*(1-clay[...,None])+tile*clay[...,None]
    painted = painted*(1-moss[...,None])+olive*moss[...,None]
    # Keep a little original pigment distinction; remove blue photographic cast.
    warm_source = luma[...,None]+(src-luma[...,None])*.52
    return np.clip(.94*painted+.06*warm_source,0,255)


def style_atlas(image, roof):
    # Edge-preserving smoothing, performed offline so runtime remains a single
    # opaque material. Preserve masonry boundaries and tile rows but suppress
    # high-frequency photogrammetry speckle and photographic surface noise.
    original=np.asarray(image.convert('RGB'), np.uint8)
    medium=cv2.bilateralFilter(original, 11, 23, 3.0)
    low=cv2.resize(medium,(1024,1024),interpolation=cv2.INTER_AREA)
    low=cv2.bilateralFilter(low,9,23,3.0)
    broad=cv2.resize(low,original.shape[:2][::-1],interpolation=cv2.INTER_LINEAR)
    base=medium.astype(np.float32)*.67+broad.astype(np.float32)*.21+original.astype(np.float32)*.12
    result=grade(base,roof)
    # The lower-right white patch multiplies fallback vertex colors. Preserve
    # it exactly, including a generous border for mipmaps and compression.
    result[1575:1705,1575:1705]=255
    return Image.fromarray(np.rint(result).astype(np.uint8),'RGB')


def git_blob(raw):
    return hashlib.sha1(f'blob {len(raw)}\0'.encode()+raw).hexdigest()


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('original',type=Path); parser.add_argument('output',type=Path)
    args=parser.parse_args(); source=args.original; out=args.output; out.mkdir(parents=True,exist_ok=True)
    image=Image.open(source/'albedo.webp'); assert image.size==(2048,2048)
    j,raw,pos,norm,uv,col,tri=read_mesh(source/'near.gltf')
    mask=roof_atlas_mask(uv,pos,norm,tri,image.width)
    style_atlas(image,mask).save(out/'living_fresco.webp', 'WEBP',quality=90,method=6)
    check=np.asarray(Image.open(out/'living_fresco.webp')); assert np.min(check[1620:1657,1620:1657])>=253
    reports={}
    for name in ('near','mid','far'):
        path=source/(name+'.gltf'); j,raw,pos,norm,uv,col,tri=read_mesh(path)
        before=bytes(raw); original_rgb=col[:,:3].copy()
        # All constant-patch UVs are source-derived linear vertex colors.
        # Ordinary textured vertices stay pure white and use the painted atlas.
        fallback=np.all(np.isclose(uv,[.8,.8],atol=1e-5),axis=1)
        s=linear_to_srgb(original_rgb[fallback].astype(np.float32)/255)
        roof=roof_hint(pos[fallback,1],np.abs(norm[fallback,1]))
        col[fallback,:3]=np.rint(srgb_to_linear(grade(s,roof))*255).astype(np.uint8)
        view=j['bufferViews'][j['accessors'][j['meshes'][0]['primitives'][0]['attributes']['COLOR_0']]['bufferView']]
        a=view['byteOffset']; end=a+view['byteLength']; assert before[:a]==bytes(raw[:a]) and before[end:]==bytes(raw[end:]); assert np.array_equal(np.frombuffer(before,dtype=np.uint8)[a:end].reshape(-1,4)[:,3],col[:,3]); assert np.array_equal(original_rgb[~fallback],col[~fallback,:3])
        j['buffers'][0]['uri']='data:application/octet-stream;base64,'+base64.b64encode(raw).decode('ascii')
        new=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode()
        (out/path.name).write_bytes(new)
        reports[name]={'triangles':len(tri),'vertices':len(pos),'fallback_vertices':int(fallback.sum()),'changed_color_vertices':int(np.any(col[:,:3]!=original_rgb,axis=1).sum()),'position_normal_uv_and_indices_unchanged':True,'unchanged_non_color_buffer_sha256':hashlib.sha256(before[:a]+before[end:]).hexdigest(),'source_blob':git_blob(path.read_bytes()),'styled_blob':git_blob(new)}
    report={'style':'The Living Fresco - Sacred Hill','source_commit':'bdca5717e5c2e44e561f47ca055db6d37e2d1f90','source_atlas_blob':git_blob((source/'albedo.webp').read_bytes()),'styled_atlas_blob':git_blob((out/'living_fresco.webp').read_bytes()),'atlas_size':[2048,2048],'atlas_bytes':(out/'living_fresco.webp').stat().st_size,'lods':reports}
    (out/'fresco_report.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2))

if __name__=='__main__': main()

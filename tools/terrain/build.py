"""Offline authoring. Run from this folder with the extracted source TIFF."""
import hashlib, heapq, json, math, sys
from pathlib import Path
import numpy as np
from osgeo import gdal, osr
from scipy import ndimage as ndi

source = Path(sys.argv[1])
if hashlib.sha256(source.read_bytes()).hexdigest() != 'ae4ddbf32e0eca91600ec39950594a0971c8165bb230506386e5f49d96fb119c':
    raise ValueError('Expected original V4_1_45.18_42.26.tif')
dem = gdal.Open(str(source))
height = dem.ReadAsArray().astype('float32')
h, w = height.shape
x0, step, _, y0, _, _ = dem.GetGeoTransform()
geo = osr.SpatialReference()
geo.ImportFromEPSG(4326)
geo.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
project = osr.CoordinateTransformation(geo, dem.GetSpatialRef())
data = json.loads(Path('routes.json').read_text())
anchors = data['anchors_lon_lat_radius_m']
scale = 8
pixel = step / scale
mask = np.zeros((h*scale, w*scale), 'uint16')

def point(a):
    lon, lat = anchors[a][:2] if isinstance(a, str) else a
    x, y, _ = project.TransformPoint(lon, lat)
    return ((x-x0)/step, (y0-y)/step)

def route(start, end):
    # A* favours gentle gradients locally. No absolute elevation cutoff.
    a, b = [tuple(map(int, p)) for p in (start, end)]
    cost, prev, queue = {a:0}, {}, [(0,0,a)]
    while queue:
        _, g, p = heapq.heappop(queue)
        if p == b:
            path = [end]
            while p != a:
                p = prev[p]
                if p != a:
                    path.append((p[0]+.5,p[1]+.5))
            return [start]+path[::-1]
        if g > cost[p]:
            continue
        x,y = p
        for i,j in ((1,0),(0,1),(-1,0),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            u,v = q = (x+i,y+j)
            if not (0<=u<w and 0<=v<h):
                continue
            d = math.hypot(i,j)
            slope = (float(height[v,u])-float(height[y,x]))/(step*d)
            new = g + d*(1+16*slope*slope)
            if new < cost.get(q,math.inf):
                cost[q], prev[q] = new,p
                heapq.heappush(queue,(new+math.dist(q,b),new,q))
    raise ValueError('Disconnected anchors')

def paint(a,b,r):
    # Distance to a line segment, in mask pixel-centre coordinates.
    x,y = np.array(a)*scale
    u,v = np.array(b)*scale
    radius = r/pixel
    margin = radius+5
    left,top = int(min(x,u)-margin),int(min(y,v)-margin)
    assert left>=0 and top>=0 and max(x,u)+margin<w*scale and max(y,v)+margin<h*scale
    tile = mask[top:int(max(y,v)+margin),left:int(max(x,u)+margin)]
    Y,X = np.ogrid[:tile.shape[0],:tile.shape[1]]
    X,Y = X+left+.5-x,Y+top+.5-y
    dx,dy = u-x,v-y
    t = np.clip((X*dx+Y*dy)/max(dx*dx+dy*dy,1e-10),0,1)
    weight = np.clip(1-(np.hypot(X-t*dx,Y-t*dy)-radius)/4,0,1)
    np.maximum(tile,np.rint(weight*65535).astype('uint16'),out=tile)

paths = []
for kind,r,*stops in data['routes']:
    nodes = list(map(point,stops))
    path = [nodes[0]]
    for a,b in zip(nodes,nodes[1:]):
        path.extend(route(a,b)[1:])
    for a,b in zip(path,path[1:]):
        paint(a,b,r)
    paths.append((kind,path))
for key,(_,_,radius) in anchors.items():
    paint(point(key),point(key),radius)

assert ndi.label(mask==65535)[1]==1
assert all(mask[int(y*scale),int(x*scale)]==65535 for x,y in map(point,anchors))
out = gdal.GetDriverByName('GTiff').Create('playable.tif',w*scale,h*scale,1,gdal.GDT_UInt16,
    options=['COMPRESS=DEFLATE','TILED=YES'])
out.SetGeoTransform((x0,pixel,0,y0,0,-pixel))
out.SetProjection(dem.GetProjection())
out.GetRasterBand(1).WriteArray(mask)
out = None
assert np.array_equal(gdal.Open('playable.tif').ReadAsArray(),mask)
covered = height[(mask==65535).reshape(h,scale,w,scale).any(axis=(1,3))]
print('Core km2, fraction, source elevation range, unique weights',
      (mask==65535).sum()*pixel**2/1e6,(mask==65535).mean(),covered.min(),covered.max(),np.unique(mask).size)

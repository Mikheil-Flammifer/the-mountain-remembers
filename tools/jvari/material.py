"""Bake one UV sheet for the church, in metres. All grain is generated offline."""
import subprocess
import numpy as np
from scipy.ndimage import map_coordinates

SIZE = 2048
WALL_SCALE = 108
TILE_SCALE = 104
TINT = (165, 143, 114)


def noise(rng, x, y, period):
    grid = rng.normal(size=(int(y.max()/period)+5, int(x.max()/period)+5)).astype('f')
    return map_coordinates(grid, (1+y/period, 1+x/period), order=1)


def grain(rng, size):
    y, x = np.indices(size, dtype='f')
    n = lambda k: noise(rng, x, y, k)
    fleck = n(1)
    stain = n(49)
    pits = np.clip(-fleck - n(3)*.42 - 1.32, 0, 1)
    value = 5.3*stain + 4.7*n(19) + 3.8*n(7) + 3.5*n(3) + 4.6*fleck - 14*pits
    return x, y, value, stain


def stone(rng):
    x, y, value, stain = grain(rng, (1536, 1536))
    n = lambda k: noise(rng, x, y, k)
    # Irregular running bond. A chipped bevel above and below a fine mortar line.
    x += 1.0*n(12) + .52*n(2)
    y += 1.3*n(62) + .55*n(4) + .38*n(1)
    rows = np.cumsum(rng.uniform(31, 52, 56)) - 62
    row = np.searchsorted(rows, y)
    edges = np.cumsum(rng.uniform(48, 123, (len(rows), 40)), axis=1) - rng.uniform(134, 170, (len(rows), 1))
    col = np.empty_like(row)
    for i in np.unique(row):
        mask = row == i
        col[mask] = np.searchsorted(edges[i], x[mask])
    l, r = x-edges[row,col-1], edges[row,col]-x
    t, b = y-rows[row-1], rows[row]-y
    def fade(d, w):
        return np.clip(1-d/w,0,1)
    joint = np.minimum.reduce([l,r,t,b])
    chips = np.maximum(0, n(6) + n(2)*.6 - .65)
    wear = fade(joint, 1.4+1.35*chips)
    value += (rng.normal(0,6.7,edges.shape)[row,col] + 12*fade(t,5) + 6*fade(l,4)
              - 19*fade(b,4) - 11*fade(r,4) - wear*(42+7*n(4)) - 5*fade(joint,8))
    # Soft staining under joints, sporadic mineral patina and damp lower courses.
    veins = noise(rng,x,y*.19,6)
    mineral = np.clip(.56*n(31)+.32*n(9)+veins*.26-.3,0,1)
    value -= mineral*15 + np.clip((y-1315+19*n(27))/146,0,1)*(12+5*veins)
    hue = rng.normal(0,1,edges.shape)[row,col] + .32*stain
    return TINT - mineral[...,None]*[6,1,0] + value[...,None] + hue[...,None]*[4.0,1,-4.3]


def tiles(rng):
    x, y, value, stain = grain(rng, (512,1536))
    # Curved clay pans with overlapping lips, repeated down each roof plane.
    x += noise(rng,x,y,23)*.44
    y += noise(rng,x,y,7)*.5
    u = x / 25
    v = y / 37 + rng.uniform(-.05,.05,70)[u.astype(int)]
    roll = np.cos(2*np.pi*(u-.22))
    lip = np.minimum(v%1,1-v%1)
    value += 15*roll - 30*np.exp(-((u%1)/.093)**2) - 29*np.clip(1-lip*11,0,1)
    value += 13*np.clip(1-np.abs(v%1-.90)*10,0,1)
    value += rng.normal(0,9,(21,70))[v.astype(int),u.astype(int)]
    return [132,76,52]+value[...,None]+stain[...,None]*[5,1,-1]


def bake(output):
    rng = np.random.default_rng(604)
    sheet = np.empty((SIZE,SIZE,3), dtype='u1')
    sheet[:1536,:1536] = np.clip(stone(rng), 0, 255)
    sheet[1536:,:1536] = np.clip(tiles(rng), 0, 255)
    x,y,g,s = grain(rng,(1024,512))
    sheet[:1024,1536:] = np.clip([172,151,121]+g[...,None],0,255)
    wood = noise(rng,x,y*.068,3)*9 + 4*np.sin(x*.83+s*2) + g*.53
    sheet[1024:,1536:] = np.clip([87,53,32]+wood[...,None],0,255)
    subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24',
                    '-s','2048x2048','-i','-','-frames:v','1','-c:v','libwebp',
                    '-quality','91','-compression_level','6',str(output)], input=sheet.tobytes(),check=True)

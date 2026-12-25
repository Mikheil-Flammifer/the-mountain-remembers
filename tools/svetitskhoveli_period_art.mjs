// The 4 × 4 atlas contains the distinct paintings and furnishing ornament.
export const Fresco = Object.freeze({
 // Tile 3 (Second Coming) remains unused in the source sheet.
 mariam: 0, alexander: 1, canopySaints: 2,
 canopy: 4, prophets: 5, ornament: 6, annunciation: 7,
 council: 8, abraham: 9, trinity: 10, teachers: 11,
 healing: 12, constantine: 13, blessing: 14, canopyScenes: 15,
});

export function frescoUV(slot, u, v) {
 const inset = .014;
 return [
  (slot % 4 + inset + (1 - 2 * inset) * u) / 4,
  1 - (Math.floor(slot / 4) + 1 - inset - (1 - 2 * inset) * v) / 4,
 ];
}

const QUAD = [[0, 0], [1, 0], [1, 1], [0, 1]];
const TAU = Math.PI * 2;


// Interior coordinates run east along -Z and south along +X.
function baptismalFont({profile,face,collision}) {
 const x=3.38,z=21.88;
 profile("stone",x,z,[[.77,.012],[.77,.13],[.64,.19],[.58,.29],[.67,.42],
  [.81,.52],[.86,.86],[.88,.92],[.88,1.01],[.70,1.01],[.65,.85],[.53,.39],[.37,.29]],20);
 profile("trim",x,z,[[.855,.83],[.877,.84],[.882,.89],[.875,.91]],20);
 face("stone",Array.from({length:20},(_,i)=>[x+.37*Math.cos(i*Math.PI/10),.29,
  z+.37*Math.sin(i*Math.PI/10)]),null,[0,1,0]);
 collision.push({name:"BaptismalFont",pos:[x,.51,z],size:[1.62,1.02,1.62]});
}

export const JERUSALEM_Z = 11.35;

function jerusalemChapel({box,face,profile,cylinder}) {
 const x=10.01,z=JERUSALEM_Z,front=8.29;
 box("trim",x,.11,z,3.72,.22,4.45,"JerusalemChapelBase");
 box("stone",x,1.91,z,3.44,3.42,4.22,"JerusalemChapel");
 box("trim",x,3.56,z,3.59,.16,4.42);
 box("stone",x,3.79,z,3.49,.33,4.28);
 // A recessed dark field surrounded by two stepped archivolts. Use a
 // tangent basis so the same stone molding follows each drum facet.
 function niche(cx,cz,nx,nz,base,spring,r,w) {
  const normal=[nx,0,nz];
  const p=(u,y,d)=>[cx+nz*u+nx*d,y,cz-nx*u+nz*d];
  const path=(radius,d)=>{
   const a=[p(-radius,base,d)];
   for(let i=0;i<=8;i++) a.push(p(-radius*Math.cos(i*Math.PI/8),spring+radius*Math.sin(i*Math.PI/8),d));
   a.push(p(radius,base,d));
   return a;
  };
  face("dark",path(r,.012),null,normal);
  const rings = [[0,.014],[.22,.63],[.44,.78],[.58,.42],[.78,.74],[1,.49],[1.05,0]]
   .map(([a,d])=>path(r+a*w,.01+d*w));
  for (let j=1;j<rings.length;j++) {
   const a=rings[j-1],b=rings[j];
   for(let i=1;i<a.length;i++) {
    face(j===3?"stone":"trim",[a[i-1],a[i],b[i],b[i-1]],null,normal);
   }
  }
 }
 niche(front,z,-1,0,.215,1.83,.49,.32);
 for (const s of [-1,1]) {
  const sideZ=z+s*1.48;
  niche(front,sideZ,-1,0,1.39,2.43,.142,.236);
  box("trim",front-.074,1.35,sideZ,.19,.105,.81);
  box("trim",front-.043,1.07,z+s*.035,.054,.07,.05);
 }
 box("trim",front-.045,2.91,z,.105,.46,.078);
 box("trim",front-.045,2.98,z,.105,.072,.34);
 box("trim",front-.12,.21,z,.44,.07,1.76);
 // Ten flat faces, each with a slender window. The central one faces the nave.
 cylinder("stone",x,4.07,z,1.40,1.29,.32,20);
 const radius=1.26, step=TAU/10;
 for (let i=0;i<10;i++) {
  const angle=i*step,nx=Math.cos(angle),nz=Math.sin(angle);
  const point=(a,y)=>[x+radius*Math.cos(a),y,z+radius*Math.sin(a)];
  const a=angle-step/2,b=angle+step/2,d=radius*Math.cos(step/2);
  face("stone",[point(a,4.18),point(b,4.18),point(b,5.97),point(a,5.97)],null,[nx,0,nz]);
  niche(x+nx*d,z+nz*d,nx,nz,4.53,5.41,.089,.17);
  const corbel=point(a,5.86);
  box("trim",...corbel,.142,.24,.142);
 }
 profile("trim",x,z,[[1.17,4.21],[1.33,4.24],[1.34,4.34],[1.19,4.42]],20);
 cylinder("trim",x,6.01,z,1.34,1.41,.16,20);
 cylinder("stone",x,6.51,z,1.40,.104,.86,20);
 cylinder("trim",x,6.99,z,.113,.076,.14,10);
}

// Follow the flat shaft and the two octagonal ribs on each pier. Keep
// the image projected straight across, including over the angled faces.
function pierPainting(face, material, uv, x, z, nx, nz, width, bottom, height) {
 const corner = .31/Math.SQRT2;
 const flat = .52-corner, peak = .52+.31;
 const edge = peak-(width/2-.52)*(.31-corner)/corner;
 const profile = [[-width/2,edge],[-.52,peak],[-flat,.74],[flat,.74],[.52,peak],[width/2,edge]];
 for (let i=0;i<profile.length-1;i++) {
  const points = QUAD.map(([u,v])=>{
   const [s,d] = profile[i+u];
   return [x+nz*s+nx*(d+.012),bottom+height*v,z-nx*s+nz*(d+.012)];
  });
  face(material,points,QUAD.map(([u,v])=>uv(.5+profile[i+u][0]/width,v)),[nx,0,nz]);
 }
}

// Three pairs inspired by Georgian church painting. Their positions here
// are game choices, recorded separately from the cathedral's surviving art.
export function naveSaints(face) {
 const panels = [
  ["george",   "Western north pier, west",    -6,14, 0,1],
  ["theodore", "Western south pier, west",     6,14, 0,1],
  ["michael",  "Western north pier, south",   -6,14, 1,0],
  ["gabriel",  "Western south pier, north",    6,14,-1,0],
  ["peter",    "Northeast crossing pier, south",-6,-8, 1,0],
  ["paul",     "Southeast crossing pier, north", 6,-8,-1,0]
 ];
 // Measured red dividers in nave_saints.webp. Inset the UVs into the borders.
 const edges = [0,295,591,886,1182,1478,1774];
 const placements = {};
 panels.forEach(([name,location,x,z,nx,nz],i)=>{
  // Turn Theodore toward George and both apostles toward the sanctuary.
  let left = edges[i]+3, right = edges[i+1]-3;
  if (name==="theodore" || name==="paul") [left,right] = [right,left];
  const uv = (u,v)=>[(left+u*(right-left))/1774,1-(884-881*v)/887];
  // Lift the eastern pair clear of the canopy above the reserved seat.
  pierPainting(face,"saints",uv,x,z,nx,nz,1.40,z===-8 ? 3.18 : 1.23,4.24);
  placements[name] = location;
 });
 return placements;
}

function crossingPaintings(face) {
 // Pixel edges in crossing_piers.webp. Keep the earlier donor portraits
 // below the north and east paintings on the southwest pier.
 const panels = [
  ["angelAndChrist", "Southwest pier, west", 3,376, 4,0,1, 2.89],
  ["chaliceSaints", "Southwest pier, north", 383,766, 4,-1,0, 4.60],
  ["virginAndChild", "Southwest pier, east", 773,1155, 4,0,-1, 3.78],
  ["seraphMedallionsAndChurch", "Southeast pier, west", 1162,1533, -8,0,1, 1.28]
 ];
 const pixel = (x,y) => [x/1536,1-y/1024];
 const placements = {};
 for (const [subject,location,left,right,z,nx,nz,bottom] of panels) {
  const width = 1.40;
  pierPainting(face,"piers",(u,v)=>pixel(left+u*(right-left),1021-1018*v),
   6,z,nx,nz,width,bottom,width*1018/(right-left));
  placements[subject] = location;
 }

 // The underside and the projecting trim have different facet counts.
 // Reuse the chalice panel's upper vine, turning it back at each repeat.
 for (const [segments,skip,repeat] of [[16,2,3],[12,1,2]]) {
  const trim = segments === 12;
  for (let i=skip; i<segments-skip; i++) {
   const mid = (i+.5)*Math.PI/segments;
   const points = QUAD.map(([u,v])=>{
    const a = (i+u)*Math.PI/segments;
    const r = trim ? 5.002+.156*v : 4.987;
    // End before the projecting window jamb at x = 5.905.
    return [trim ? 5.523 : 5.69+.20*v,6.9+r*Math.sin(a),9+r*Math.cos(a)];
   });
   const uv = QUAD.map(([u,v])=>{
    const t = (i-skip+u)/repeat;
    return pixel(409+328*(1-Math.abs(t%2-1)),27-24*v);
   });
   face("piers",points,uv,trim ? [-1,0,0] : [0,-Math.sin(mid),-Math.cos(mid)]);
  }
 }
 placements.vine = "Southwest nave arch, soffit and trim";
 return placements;
}

function northArch(face, art) {
 // Opposite the Pillar, the two inner faces look across the open bay.
 pierPainting(face,"mural",art.register("christopher","Western north pier, east face"),
  -6,14,0,-1,1.35,1.23,4.05);
 pierPainting(face,"mural",art.register("femaleMartyr","Northwest crossing pier, west face"),
  -6,4,0,1,1.35,1.23,4.05);
 for (const [king,z] of [["solomon",14],["david",4]]) {
  pierPainting(face,"mural",art.register(king,"North arch, facing the nave"),
   -6,z,1,0,1.33,6.93,3.99);
 }

 // Two roundels per facet across the crown. Interpolate along the chord
 // to keep the shared edges flush with the sixteen-sided stone archivolt.
 const martyrs = art.register("martyrs","Sixteen martyr medallions on the north arch");
 for (let i=0;i<16;i++) {
  const segment = 4+Math.floor(i/2);
  const a=segment*Math.PI/16, b=a+Math.PI/16;
  const corners = QUAD.map(([u,v])=>{
   const t=(i%2+u)/2, r=5.015+.52*v;
   return [-5.523,6.9+r*((1-t)*Math.sin(a)+t*Math.sin(b)),9+r*((1-t)*Math.cos(a)+t*Math.cos(b))];
  });
  face("mural",corners,QUAD.map(([u,v])=>martyrs((i%4+.015+.97*u)/4,
   (3-Math.floor(i/4)+.015+.97*v)/4)),[1,0,0]);
 }
}

export function periodDecor({face, box, arch, cylinder, profile, candle, flame, collision, recordFresco, art}) {
 const painting = (texture, point, normal) =>
  face("fresco", QUAD.map(([u, v]) => point(u, v)), QUAD.map(([u, v]) => texture(u, v)), normal);
 const wallPanel = (texture, x, z, width, bottom, height, nx, nz) =>
  painting(texture, (u, v) => [x + nz * width * (u - .5), bottom + v * height,
   z - nx * width * (u - .5)], [nx, 0, nz]);
 const ornamentPanel = ([low, high], ...surface) =>
  wallPanel((u, v) => frescoUV(Fresco.ornament, u, low + (high - low) * v), ...surface);
 const vine = [.025, .294], stars = [.355, .626];

 // The north wall of this bay springs into a barrel vault at 12 m.
 // Follow its curve just above the arch, clear of the window and stone ribs.
 function northRegister(name,center,width,start,end) {
  const location = "North arch, western arm";
  const mural = name==="unsleepingEye";
  const uv = mural ? art.register(name,location) : frescoUV.bind(null,recordFresco(name,location));
  for (let i=0; i<6; i++) {
   const corners = QUAD.map(([u,v]) => [u,(i+v)/6]);
   const points = corners.map(([u,v]) => {
    const a = start+(end-start)*v;
    return [-6.035*Math.cos(a),12+6.035*Math.sin(a),center+width*(.5-u)];
   });
   face(mural?"mural":"fresco",points,corners.map(([u,v])=>uv(u,v)),[1,-1,0]);
  }
 }
 const main = ["trinity","council","abraham","annunciation"];
 main.forEach((name,i)=>northRegister(name,7.60,3.04,.165+i*.30,.462+i*.30));
 const left = ["constantine","unsleepingEye","healing","teachers"];
 left.forEach((name,i)=>northRegister(name,10.72,3.16,.165+i*.30,.462+i*.30));
 northArch(face,art);

 // Mariam is on the east face and Alexander on the north face of the
 // southwestern pier. The unnamed young ruler belongs to the opposite pier.
 recordFresco("mariam", "Southwest pier, east face, Queen Mariam and Otia");
 wallPanel((u,v)=>[(2+252*u)/2048,1-(510-508*v)/2048],6,3.157,1.4,1.55,2.15,0,-1);
 const alexander = recordFresco("alexander","Southwest pier, north face");
 wallPanel((u,v)=>frescoUV(alexander,u,v),5.157,4,1.55,1.23,3.28,-1,0);
 const blessing = recordFresco("blessing","Northwest crossing pier, east face");
 pierPainting(face,"fresco",(u,v)=>frescoUV(blessing,u,v),-6,4,0,-1,1.42,1.23,3.28);

 for (const side of [-1, 1]) {
  const suffix = side < 0 ? "North" : "South";
  // Leave the easternmost south bay open for the Jerusalem chapel's drum.
  const firstBay = side > 0 ? 1 : 0;
  const cut = firstBay * 4.20, center = 16.49 + cut/2;
  box("trim", side * 9.93, 5.50, center, 3.74, .34, 13.86-cut, suffix + "GalleryDeck");
  box("dark", side * 9.82, 5.30, center, 3.59, .10, 13.75-cut);
  box("trim", side * 8.10, 5.64, center, .30, .44, 13.93-cut);
  box("dark", side * 7.99, 6.39, center, .19, .14, 13.83-cut);
  box("trim", side * 7.98, 5.76, center, .18, .16, 13.80-cut);
  const posts = 30-firstBay*10;
  for (let post = 0; post <= posts; post++) {
   const z = 9.65 + cut + post * (13.65-cut)/posts;
   const radius = post % 5 === 0 ? .091 : .052;
   cylinder("dark", side * 8.0, 6.08, z, radius * 1.18, radius, .62, 6);
   if (post % 5 === 0) box("gold", side * 7.989, 6.24, z, .16, .046, .162);
  }
  for (const z of [10.05, 14.25, 18.85, 23.03].slice(firstBay)) {
   cylinder("trim", side * 8.25, 2.69, z, .19, .19, 4.87, 8);
   box("trim", side * 8.25, .16, z, .51, .32, .54);
   collision.push({name: suffix + "GalleryColumn" + Math.round(z), pos: [side * 8.25, 2.6, z],
    size: [.41, 5.2, .43]});
   box("trim", side * 8.25, 5.15, z, .61, .35, .55);
  }
  for (const [z, radius] of [[12.15, 2.10], [16.55, 2.3], [20.94, 2.09]].slice(firstBay)) {
   arch("trim", side * 8.24, z, 3.19, radius, .17, .29, "z", 12);
  }
  // A short second tier is set back into the west end of each vaulted aisle.
  const upperX = side * 9.66, upperZ = 21.33;
  box("trim", upperX, 7.65, upperZ, 2.65, .22, 4.42, suffix + "UpperGallery");
  box("dark", upperX, 7.51, upperZ, 2.57, .075, 4.34);
  box("dark", side * 8.32, 8.46, upperZ, .16, .12, 4.40);
  box("trim", side * 8.32, 7.78, upperZ, .20, .15, 4.46);
  for (let i = 0; i < 11; i++) {
   cylinder("dark", side * 8.32, 8.12, 19.19 + i * .429, .055, .049, .62, 6);
  }
  for (const z of [19.18, 23.48]) {
   cylinder("trim", side * 8.41, 6.55, z, .12, .10, 1.96, 8);
   box("dark", upperX, 8.46, z, 2.68, .12, .16);
   for (const x of [8.74, 9.17, 9.60, 10.03, 10.46, 10.89]) {
    cylinder("dark", side * x, 8.12, z, .049, .046, .62, 6);
   }
  }
 }

 baptismalFont({profile,face,collision});
 jerusalemChapel({box,face,profile,cylinder});

 // Narrow carved stands with gilded crosses at the heads of the aisles.
 for (const [x, z, motif, name] of [[-8.10, -8.14, vine, "NorthIconStand"],
  [9.35, 3.65, stars, "SouthIconStand"]]) {
  box("trim", x, .20, z, .79, .40, .52, name);
  box("dark", x, .62, z - .08, .14, .53, .16);
  box("dark", x, 1.33, z, .83, 1.17, .18);
  ornamentPanel(motif, x, z + .095, .64, .87, .87, 0, 1);
  box("gold", x, 1.31, z + .109, .047, .57, .023);
  box("gold", x, 1.41, z + .109, .36, .047, .023);
  for (const side of [-1, 1]) {
   box("gold", x + side * .382, 1.32, z + .10, .031, 1.01, .029);
   box("gold", x, 1.32 + side * .487, z + .10, .76, .039, .029);
  }
 }

 // Two suspended bronze crowns. Flame geometry is shared with the votives.
 for (const [x, y, z, r, anchors, high] of [[0, 8.95, -1.5, 1.78, 12, 15.0],
  [0, 7.22, 17.2, 1.28, 8, 13.5]]) {
  profile("dark", x, z, [[r - .10, y], [r, y], [r, y + .19], [r - .10, y + .19],
   [r - .10, y]], 24);
  profile("gold", x, z, [[r + .012, y + .024], [r + .013, y + .056]], 24);
  profile("gold", x, z, [[r + .011, y + .142], [r + .013, y + .177]], 24);
  for (let i = 0; i < anchors; i++) {
   const a = i * TAU / anchors;
   const position = [x + r * Math.cos(a), z + r * Math.sin(a)];
   cylinder("gold", position[0], y + .195, position[1], .059, .077, .12, 8);
   candle(position[0], y + .24, position[1], .17 + (i % 3) * .044, .022, true, .008, a);
  }
  for (let i = 0; i < 4; i++) {
   const a = Math.PI * (i * .5 + .16), dx = r * Math.cos(a), dz = r * Math.sin(a);
   const chainEnd = [x, y + 1.97, z];
   for (const side of [-1, 1]) {
    face("dark", [[x + dx - side * .018, y + .17, z + dz],
     [x + dx + side * .018, y + .17, z + dz], [chainEnd[0] + side * .018, chainEnd[1], chainEnd[2]],
     [chainEnd[0] - side * .018, chainEnd[1], chainEnd[2]]]);
   }
  }
  cylinder("dark", x, (high + y + 1.9) / 2, z, .022, .022, high - y - 1.9, 6);
 }
 // Small sanctuary vigil lights read near the surviving painted screen.
 for (const x of [-1.01, 1.01]) {
  profile("gold", x, -19.03, [[.07, 1.68], [.10, 1.70], [.073, 1.76], [.056, 1.86]], 8);
  flame(x, 1.84, -19.03, .087, .007, x);
 }
 return crossingPaintings(face);
}


// Eight exterior saints, two rows of eight prophets and two rows of four scenes.
// Use the measured borders between portraits and stay just inside the red rules.
function canopyUV(slot, index, u, v) {
 const edges = slot === Fresco.canopySaints ? [0,64,129,192,256,320,385,448,512]
  : slot === Fresco.canopyScenes ? [0,128,256,384,512]
  : index < 8 ? [0,67,131,194,256,319,383,447,512] : [0,66,130,194,257,321,384,448,512];
 const col = index % (edges.length-1), row = Math.floor(index/(edges.length-1));
 const height = slot === Fresco.canopySaints ? 512 : 256;
 const px = edges[col]+1.5+(edges[col+1]-edges[col]-3)*u;
 const py = height*row+2+(height-4)*(1-v);
 return [(slot%4+px/512)/4,1-(Math.floor(slot/4)+py/512)/4];
}

// The right half of the donor tile holds the throne paintings. The top
// two rows contain seven medallions and interlace, the bottom four scenes.
function throneUV(index,u,v) {
 const height = index<8 ? 128 : 256;
 const y = index<8 ? 128*Math.floor(index/4) : 256;
 return [(256+64*(index%4)+1+62*u)/2048,1-(y+2+(height-4)*(1-v))/2048];
}

function paintedArch(face, p, normal, side, half, r, spring, top, tall) {
 // Meet the adjacent arch at the same corner as the painted ceiling.
 const back = r, front = half+.012;
 const ornament = tall ? (u,v)=>frescoUV(Fresco.ornament,u,.025+.263*v) : (u,v)=>throneUV(7,u,v);
 const lower = tall ? 2.98 : 1.42;
 for (const sign of [-1,1]) {
  const index = 2*side + (sign > 0 ? 1 : 0);
  const inward = [-sign*normal[2],0,sign*normal[0]];
  const across = u => sign > 0 ? u : 1-u;
  const paint = (point, uv, direction) =>
   face("fresco",QUAD.map(([u,v])=>point(u,v)),QUAD.map(([u,v])=>uv(u,v)),direction);
  const post = (bottom,end,uv) => paint((u,v)=>p(sign*(r+(half-r)*across(u)),bottom+(end-bottom)*v),uv,normal);
  if (tall || side===3) {
   post(lower,spring,(u,v)=>canopyUV(Fresco.canopySaints,index,u,v));
  } else if (side===2) {
   // Two Evangelists on each east post, separated by painted scrollwork.
   const first = sign<0 ? 0 : 1;
   post(lower,lower+.29,(u,v)=>throneUV(first+2,u,v));
   post(lower+.29,spring-.40,ornament);
   post(spring-.40,spring-.11,(u,v)=>throneUV(first,u,v));
   post(spring-.11,spring,ornament);
  } else {
   // Jacob's Ladder is on the left when facing the north opening.
   const scene = side===1 ? index-2 : index+2;
   post(lower,spring-.11,(u,v)=>throneUV(8+scene,u,v));
   post(spring-.11,spring,ornament);
  }
  const reveal = tall ? r : r-.011; // Throne stone starts at .675 m.
  paint((u,v)=>p(sign*reveal,lower+(spring-lower)*v,back+(front-back)*u),
   (u,v)=>canopyUV(Fresco.prophets,index,across(u),v),inward);

  // Measure each half from its foot to the crown. Keep the painted underside
  // slightly inside the stone radius so it never shares a plane with the arch.
  const arc = (i,d,rad=r-.006) => p(sign*rad*Math.cos(Math.PI*i/12),
   spring+rad*Math.sin(Math.PI*i/12),d);
  const rim = r+.059;
  for (let i=0;i<6;i++) {
   paint((u,v)=>arc(i+v,back+(front-back)*u),
    (u,v)=>canopyUV(Fresco.prophets,8+index,across(u),(i+v)/6),[0,-1,0]);
   paint((u,v)=>arc(i+u,front,r-.006+(rim-r+.006)*v),
    (u,v)=>ornament((i+u)/6,v),normal);
   // Close the back of the spandrel above the opening.
   paint((u,v)=>p(sign*r*Math.cos(Math.PI*(i+u)/12),
    top*v+(1-v)*(spring+(r-.006)*Math.sin(Math.PI*(i+u)/12)),back),
    (u,v)=>frescoUV(Fresco.ornament,(i+u)/6,.355+.26*v),normal.map(n=>-n));
  }
  // Project the scene flat on the spandrel. Clip the lower corner to the
  // arch instead of stretching the figures to follow the curve.
  const edge = t => rim*Math.cos(Math.PI*t/12);
  const height = t => spring+rim*Math.sin(Math.PI*t/12);
  const width = half-edge(3), base = height(1);
  paint((u,v)=>p(sign*(half+(edge(v)-half)*u),height(v)),ornament,normal);
  for (let i=1;i<=3;i++) {
   const offset = (u,v) => u*(half-edge(Math.min(i+v,3)));
   const y = v => i===3 && v===1 ? top : height(i+v);
   paint((u,v)=>p(sign*(half-offset(u,v)),y(v)),
    (u,v)=> {
     const s=1-across(offset(u,v)/width), t=(y(v)-base)/(top-base);
     return tall ? canopyUV(Fresco.canopyScenes,index,s,t) : ornament(s,t);
    },normal);
  }
  for (let i=3;i<6;i++) {
   paint((u,v)=>p(sign*edge(i+u),top*v+(1-v)*height(i+u)),
    (u,v)=>ornament((i-3+u)/3,v),normal);
  }
  if (!tall && side===2) {
   // Annunciation above the east opening, Gabriel on the viewer's left.
   paint((u,v)=>p(sign*.68+.306*(u-.5),3.18+.306*v,front+.004),
    (u,v)=>throneUV(index,u,v),normal);
  }
 }
}

// The two neighboring baldachins share a square plan. Wrap the paint around
// the reveals and fill the spandrels between the arch and the roof course.
export function paintedCover({face,box,profile,recordFresco},x,z,tall) {
 const [half,r,spring,top,roof,overhang,rise] = tall
  ? [1.365,1.01,4.35,5.45,5.78,1.57,1.17]
  : [.965,.68,2.73,3.52,3.86,1.12,.69];
 const material = tall ? "dark" : "trim";
 box(material,x,roof+.045,z,2*overhang,.105,2*overhang);
 if (tall) {
  const ceiling = recordFresco("canopy","Pantocrator and four gilded cherubs above the Pillar");
  recordFresco("canopySaints","Eight saints on the outer canopy uprights");
  recordFresco("prophets","Eight prophets on the inner uprights and eight under the arches");
  recordFresco("canopyScenes","Eight scenes above the canopy arches");
  face("fresco",QUAD.map(([u,v])=>[x+(2*u-1)*r,top-.007,z+(2*v-1)*r]),
   QUAD.map(([u,v])=>frescoUV(ceiling,u,v)),[0,-1,0]);
 }
 // Preserve the roof mesh order. The painting pairs run west, north, east, south.
 for (const [nx,nz,side] of [[1,0,3],[-1,0,1],[0,1,0],[0,-1,2]]) {
  const p = (u,y,d=half+.012) => [x+nx*d+nz*u,y,z+nz*d-nx*u];
  const normal = [nx,0,nz];
  face(material,[p(-overhang,roof+.096,overhang),p(overhang,roof+.096,overhang),
   [x,roof+rise,z]],null,normal);
  paintedArch(face,p,normal,side,half,r,spring,top,tall);
  if (!tall) {
   for (let i=-5;i<=5;i++) {
    face("fresco",QUAD.map(([u,v])=>p((i+u-.5)*2.04/11,3.53+.15*v,1.02)),
     QUAD.map(([u,v])=>throneUV(side===2 && i===0 ? 6 : 7,u,v)),normal);
   }
  }
 }
 if (tall) {
  profile("trim",x,z,[[.155,6.87],[.135,7.02],[.077,7.1],[.046,7.19]],8);
  box("gold",x,7.33,z,.05,.43,.05);
  box("gold",x,7.38,z,.25,.049,.051);
 }
}

const DRUM_CENTER = -2;
const WH = .094;
const ANGLES = Array.from({length: 12}, (_, i) => (i + .5) * TAU / 12);

export function carveDrum(face) {
 const point = (r, y, angle) => [r * Math.cos(angle), y, DRUM_CENTER + r * Math.sin(angle)];
 const normal = angle => [-Math.cos(angle), 0, -Math.sin(angle)];
 const inner = 5.8, outer = 6.19, sill = 21.16, spring = 24.15;
 for (const [index, angle] of ANGLES.entries()) {
  const lead = angle - Math.PI / 12, trail = angle + Math.PI / 12;
  const left = angle - WH, right = angle + WH;
  const wall = (a, b, bottom, top) => face("stone", [point(inner, bottom, a), point(inner, bottom, b),
   point(inner, top, b), point(inner, top, a)], null, normal((a + b) / 2));
  for (const [a, b] of [[lead, left], [left, right], [right, trail]]) {
   wall(a, b, 20.17, sill);
  }
  // Join each curved window head to four facets of the dome. A straight
  // chord across the opening leaves a crescent of sky above the arch.
  const lintel = t => point(inner, spring + .59, t);
  const rim = t => point(inner, 26, t);
  const step = Math.PI / 24;
  face("stone", [lintel(lead), lintel(left), rim(angle-step), rim(lead)], null, normal(angle-step));
  face("stone", [lintel(right), lintel(trail), rim(trail), rim(angle+step)], null, normal(angle+step));
  face("stone", [lintel(left), rim(angle), rim(angle-step)], null, normal(angle-step));
  face("stone", [lintel(right), rim(angle+step), rim(angle)], null, normal(angle+step));
  wall(lead, left, sill, spring + .59);
  wall(right, trail, sill, spring + .59);
  const recessA = point(outer, sill, left), recessB = point(outer, sill, right);
  face("trim", [point(inner, sill, left), recessA, recessB, point(inner, sill, right)], null, [0, 1, 0]);
  for (const sign of [-1, 1]) {
   const edge = angle + sign * WH;
   const towardOpening = [sign * Math.sin(angle), 0, -sign * Math.cos(angle)];
   face("trim", [point(inner, sill, edge), point(outer, sill, edge), point(outer, spring, edge),
    point(inner, spring, edge)], null, towardOpening);
  }
  const glass = index < 2 ? "window" : "drumglazing";
  face(glass, [recessA, recessB, point(outer, spring, right), point(outer, spring, left)], null, normal(angle));
  const curve = t => [angle + WH * Math.cos(t), spring + .59 * Math.sin(t)];
  for (let i = 0; i < 10; i++) {
   const [a, y] = curve(i * Math.PI / 10);
   const [b, nextY] = curve((i + 1) * Math.PI / 10);
   face("trim", [point(inner, y, a), point(inner, nextY, b), point(outer, nextY, b),
    point(outer, y, a)], null, [0, -1, 0]);
   const upper = [point(inner, y, a), point(inner, nextY, b)];
   if (i !== 4) upper.push(point(inner, spring + .59, b));
   if (i !== 5) upper.push(point(inner, spring + .59, a));
   face("stone", upper, null, normal(angle));
   face("stone", [lintel(a), lintel(b), rim(angle)], null, normal(angle));
   face(glass, [point(outer, spring, angle), point(outer, y, a),
    point(outer, nextY, b)], null, normal(angle));
  }
 }
}

// One sun direction shared by the two southern drum openings.
const normalized = values => {
 const length = Math.hypot(...values);
 return values.map(value => value / length);
};
const cross = ([ax, ay, az], [bx, by, bz]) => [ay*bz-az*by, az*bx-ax*bz, ax*by-ay*bx];
const skyDirection = normalized([-.293, -.940, -.174]);
const tangent = normalized(cross([0, 1, 0], skyDirection));
const up = cross(skyDirection, tangent);
const along = (point, distance) => point.map((value, i) => value + distance * skyDirection[i]);

export const drumSun = ANGLES.slice(0, 2).map((angle, i) => {
 const window = [5.75 * Math.cos(angle), 22.8, DRUM_CENTER + 5.75 * Math.sin(angle)];
 return {
  name: i === 0 ? "DrumSunEast" : "DrumSunWest",
  window,
  shaft: [...tangent, ...up, ...skyDirection, ...along(window, 12.20)],
  spot: [...tangent.map(v => -v), ...up, ...skyDirection.map(v => -v), ...along(window, .08)],
  // The beam and spot meet the same flagstone patch.
  floor: along(window, (window[1] - .016) / -skyDirection[1]),
 };
});

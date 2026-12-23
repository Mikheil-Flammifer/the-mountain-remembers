// Offline extensions to the merged interior batches. Interior +X is south,
// -Z is east. All dimensions are in metres and approximate.
import {frescoUV, Fresco, paintedCover} from "./svetitskhoveli_period_art.mjs";

const PI = Math.PI;
const quad = [[0,0],[1,0],[1,1],[0,1]];
const cycle = [
 "enthroned", "pantocrator", "samaritan", "throneCeiling",
 "nicholas", "elias", "angelsNorth", "angelsSouth",
 "crucifixion", "resurrection", "ascensionOfPillar", "mirian",
 "royalPrayer", "fieryPillar", "ancientOfDays", "nino",
 "sailors", "innocents", "psalms", "armazi", "ninoHealing", "clergy", "consecration", "sudji",
 "johnAndApostles", "virginAndApostles", "archangelNorth", "archangelSouth"
];

// Pixel bounds in sanctuary_registers.webp, measured from the upper left.
const registers = {
 johnAndApostles:[4,4,1532,507], virginAndApostles:[4,516,1532,1020],
 angelsNorth:[4,1028,768,1261], angelsSouth:[768,1028,1532,1261],
 archangelNorth:[4,1268,764,2044], archangelSouth:[772,1268,1532,2044]
};

// Psalms above six inset Pillar panels in psalms_and_pillar.webp.
const history = {
 psalms:[4,4,1532,1020],
 crucifixion:[4,1029,337,1318], armazi:[346,1029,677,1318], ninoHealing:[687,1029,1020,1318],
 clergy:[4,1328,337,1664], consecration:[346,1328,677,1664], sudji:[687,1328,1020,1664]
};

export function sanctuaryArt(face) {
 const subjects = {};
 function register(name, location) {
  const slot = cycle.indexOf(name);
  if (slot < 0 || Object.hasOwn(subjects, name)) throw Error("Invalid sanctuary fresco: " + name);
  subjects[name] = location;
  if (name === "enthroned") return (u,v) => [u,v];
  if (Object.hasOwn(registers,name)) {
   const [left,top,right,bottom] = registers[name];
   return (u,v) => [(left+(right-left)*u)/1536,1-(bottom-(bottom-top)*v)/2048];
  }
  if (Object.hasOwn(history,name)) {
   const [x,y,right,bottom] = history[name];
   return (u,v) => [(x+(right-x)*u)/1536,1-(bottom-(bottom-y)*v)/1668];
  }
  // The original 4 × 4 cycle occupies the left square of the packed atlas.
  // Two landscape paintings share the remaining column, top then bottom.
  const split = 1254 / 2258;
  if (slot >= 16) {
   return (u,v) => [split + (1-split)*(.005 + .99*u), (17-slot + .008 + .984*v)/2];
  }
  return (u,v) => {
   const [x,y] = frescoUV(slot, u, v);
   return [split*x,y];
  };
 }
 function surface(name, location, point, normal, cols = 1, rows = 1) {
  const uv = register(name, location);
  const material = Object.hasOwn(registers,name) ? "registers" : Object.hasOwn(history,name) ? "history" : "mural";
  for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
   const patch = quad.map(([x,y]) => [(i+x)/cols,(j+y)/rows]);
   face(material, patch.map(([u,v]) => point(u,v)), patch.map(([u,v]) => uv(u,v)), normal);
  }
 }
 function report() {
  if (Object.keys(subjects).length !== cycle.length) throw Error("Missing sanctuary painting");
  return subjects;
 }
 return {register, surface, report};
}

export function pillarCycle(art, x, z, width) {
 function panel(name, side, nx, nz, center, bottom, w, h) {
  const r = width/2 + .012;
  art.surface(name, "Pillar, " + side, (u,v) => [
   x + nx*r + nz*(center + (u-.5)*w), bottom + h*v, z + nz*r - nx*(center + (u-.5)*w)
  ], [nx,0,nz]);
 }
 // Read each narrative face across the upper register first.
 const faces = [
  ["west",0,1,["crucifixion","resurrection","ascensionOfPillar","mirian"]],
  ["south",1,0,["royalPrayer","fieryPillar","sudji","nino"]],
  ["east",0,-1,["armazi","ninoHealing","clergy","consecration"]]
 ];
 for (const [side,nx,nz,subjects] of faces) {
  subjects.forEach((name,i) => panel(name,side,nx,nz,i%2 ? .675 : -.675,i<2 ? 1.55 : .25,1.34,1.29));
 }
 panel("ancientOfDays","north",-1,0,0,.25,2.69,2.59);
}

// Use a local tangent and inward normal so one niche fits both the
// semicircle of the apse and the straight returns of the chancel.
function episcopalSeats({face}, az, radius) {
 const seats = [];
 function seat(x,z,nx,nz,central=false) {
  seats.push([x,z]);
  const p = (u,y,d) => [x+nz*u+nx*d,y,z-nx*u+nz*d];
  const forward = [nx,0,nz], up = [0,1,0];
  function course(k, half, low, high, back, front) {
   face(k,[p(-half,low,front),p(half,low,front),p(half,high,front),p(-half,high,front)],null,forward);
   face(k,[p(-half,high,back),p(half,high,back),p(half,high,front),p(-half,high,front)],null,up);
   for (const s of [-1,1]) {
    face(k,[p(s*half,low,back),p(s*half,low,front),p(s*half,high,front),p(s*half,high,back)],null,[s*nz,0,-s*nx]);
   }
  }
  const spring = central ? 2.59 : 2.16;
  const r = central ? .51 : .445;
  course("stone",.608,.015,.58,-.08,.54);
  course("trim",.625,.58,.74,-.08,.67);
  const path = [[-r,.74]];
  for(let i=0;i<=10;i++) path.push([-r*Math.cos(PI*i/10),spring+r*Math.sin(PI*i/10)]);
  path.push([r,.74]);
  const rim = path.map(([u,y])=>[u*(r+.126)/r, y+Math.max(0,y-spring)*.126/r]);
  face("stone",path.map(([u,y])=>p(u,y,.07)),null,forward);
  // Deep reveals and a carved cross distinguish seats from open doorways.
  for (const [w,h,y] of [[.035,.29,1.69],[.21,.033,1.74]]) {
   face(central?"gold":"dark",quad.map(([u,v])=>p((u-.5)*w,y+(v-.5)*h,.079)),null,forward);
  }
  for (let i=0;i<path.length-1;i++) {
   const [a,b] = path.slice(i,i+2), [c,d] = rim.slice(i,i+2);
   const inward = [-(a[0]+b[0])*nz,-Math.max(0,a[1]+b[1]-2*spring),(a[0]+b[0])*nx];
   face("dark",[p(...a,.06),p(...b,.06),p(...b,.37),p(...a,.37)],null,inward);
   face("trim",[p(...a,.37),p(...b,.37),p(...d,.37),p(...c,.37)],null,forward);
   face("stone",[p(...c,.37),p(...d,.37),p(...d,-.02),p(...c,-.02)],null,inward.map(v=>-v));
  }
  if (central) course("gold",.6,.65,.695,.667,.68);
 }
 for (let i=0;i<13;i++) {
  const t = PI*(i+.5)/13;
  seat(radius*Math.cos(t),az-radius*Math.sin(t),-Math.cos(t),Math.sin(t),i===6);
 }
 for(const s of [-1,1]) for(const z of [az+.77,az+2.26]) seat(s*5.76,z,-s,0);
 if(seats.length !== 17) throw Error("Expected seventeen sanctuary seats");
 return seats;
}

function altarFront({box,face}, x, z, width, height) {
 // Embroidered borders share the vine strip used on the existing icon stands.
 for(const y of [height-.12, .42]) {
  face("fresco",quad.map(([u,v])=>[x+width*(u-.5),y+.145*v,z]),
   quad.map(([u,v])=>frescoUV(Fresco.ornament,u,.025+.26*v)),[0,0,1]);
 }
 const y = .5*(height+.4);
 box("gold",x,y,z+.012,.061,.58,.028);
 box("gold",x,y+.09,z+.012,.38,.056,.029);
 for(const s of [-1,1]) {
  box("gold",x+s*.18,y+.09,z+.012,.044,.12,.029);
  box("gold",x,y+s*.277,z+.012,.135,.041,.028);
 }
}

const chapelBase = .64, chapelCornice = 6.725;
const vine = (u,v) => frescoUV(Fresco.ornament,u,.025+.26*v);
const stars = (u,v) => frescoUV(Fresco.ornament,u,.355+.268*v);

// Looking east, the left wall of St Elias and right wall of St Nicholas
// are the short returns of the bema. End the paint at the opening to the nave.
function chapelWalls({face, art, recordFresco}, side, apseZ) {
 for (const inner of [true,false]) {
  const nx = inner ? side : -side;
  const x = side * (inner ? 6.44 : 11.825) + nx*.012;
  const end = inner ? -14 : -12.045;
  const width = end-apseZ, height = chapelCornice-chapelBase;
  const center = (end+apseZ)/2;
  function field(material, uv, from, to, low, high) {
   face(material,quad.map(([u,v]) => [
    x,low+(high-low)*v,center-nx*(from+(to-from)*u)
   ]),quad.map(([u,v]) => uv(u,v)),[nx,0,0]);
  }
  const half = width/2;
  if (side < 0) {
   const subject = inner ? "innocents" : "sailors";
   const uv = art.register(subject, inner ? "StNicholas, inner right wall" : "StNicholas, outer left wall");
   field("mural",uv,-half,half,chapelBase,chapelCornice);
  } else if (inner) {
   const slot = recordFresco("psalmsEnding","StElias, inner left wall, Second Coming");
   field("fresco",(u,v)=>frescoUV(slot,u,v),-half,half,chapelBase,chapelCornice);
  } else {
   // Keep the central circle round. The groups at the ends take up the
   // remainder of the wall without a break in the panorama.
   const psalms = art.register("psalms","South wall by the sanctuary, Psalms 148–150");
   // The painted rim spans x=430..1092 and has a vertical radius of about 302 px.
   const [x0,y0,x1,y1] = history.psalms;
   const edge = height*302/(y1-y0);
   const cuts = [[-half,0],[-edge,(430-x0)/(x1-x0)],[edge,(1092-x0)/(x1-x0)],[half,1]];
   for (let i=1; i<cuts.length; i++) {
    const [left,a]=cuts[i-1], [right,b]=cuts[i];
    field("history",(u,v)=>psalms(a+(b-a)*u,v),left,right,chapelBase,chapelCornice);
   }
  }
  // The longer outer wall already has a stone cornice and high windows.
  if (inner) {
   field("fresco",vine,-half,half,chapelCornice,7.07);
   field("fresco",stars,-half,half,7.07,8.30);
  }
 }
}

function chapel(ctx, side) {
 const {face, box, arch, collision, art, profile, flame} = ctx;
 const north = side < 0, name = north ? "StNicholas" : "StElias";
 const x = side*9.06, z = -21.75, radius = 2.64, spring = 6.87;
 // An open portal preserves the walk around the south wall's zodiac.
 for(const s of [-1,1]) {
  box("stone", x+s*2.29, 2.16, -11.67, .83,4.32,.75,name+"Jamb"+s);
  box("trim", x+s*2.29,.26,-11.67,.95,.52,.89);
  box("trim", x+s*2.29,4.27,-11.67,1.0,.27,.9);
 }
 arch("stone",x,-11.67,4.4,1.88,.57,.72,"x",16);
 arch("trim",x,-11.28,4.4,1.88,.15,.13,"x",16);
 arch("trim",x,z,spring,radius-.1,.22,.29,"x",16);
 function point(t,h,r=radius) {
  return [x+r*Math.cos(h)*Math.cos(t),spring+r*Math.sin(h),z-r*Math.cos(h)*Math.sin(t)];
 }
 chapelWalls(ctx,side,z);
 const patron = art.register(north?"nicholas":"elias",name+" full curved apse");
 // Use the wall itself for the fresco. Blend angular and frontal projection
 // to keep the halo round from the aisle without pinching the curved edges.
 function paintedWall(t,y) {
  return [x+radius*Math.cos(t),y,z-radius*Math.sin(t)];
 }
 function patronU(t) {
  return .38*(1-t/PI) + .62*(.5+.5*Math.cos(t));
 }
 for(let i=0;i<16;i++) {
  const a=i*PI/16, b=(i+1)*PI/16, mid=(a+b)/2;
  const normal = [-Math.cos(mid),0,Math.sin(mid)];
  const panel = (low,high) => [
   paintedWall(a,low),paintedWall(b,low),paintedWall(b,high),paintedWall(a,high)
  ];
  face("stone",panel(0,chapelBase),null,normal);
  face("mural",panel(chapelBase,spring),
   [patron(patronU(a),0),patron(patronU(b),0),patron(patronU(b),1),patron(patronU(a),1)],normal);
  // Follow the six rings of the half-dome, with the same stars as the returns.
  for(let j=0;j<6;j++) {
   const h=PI*j/12, k=PI*(j+1)/12;
   const corners = [[a,h],[b,h],[b,k]];
   if(j!==5) corners.push([a,k]);
   const uv = corners.map(([t,angle])=> {
    const r = 1-2*angle/PI;
    return stars(.5+.5*r*Math.cos(t),r*Math.sin(t));
   });
   face("fresco",corners.map(([t,angle])=>point(t,angle)),uv,[normal[0],-1,normal[2]]);
  }
 }
 for(const s of [-1,1]) {
  const cx = x + s*2.46;
  profile("trim",cx,z,[[.19,.02],[.19,.46],[.13,.57],[.11,6.44],[.19,6.58],[.19,spring]],8);
  box("trim",cx,6.73,z,.42,.26,.43);
 }
 // The well is scenery. A low stone curb leaves room to pass on either side.
 if (!north) {
  const wellZ = -17.2;
  profile("stone", x, wellZ, [[.77,.01],[.77,.15],[.69,.19],[.69,.64]],16);
  profile("trim", x, wellZ, [[.69,.64],[.78,.67],[.78,.83],[.53,.83],[.53,.09]],16);
  face("dark",Array.from({length:16},(_,i)=>[x+.54*Math.cos(i*PI/8),.095,wellZ+.54*Math.sin(i*PI/8)]),null,[0,1,0]);
  collision.push({name:"StEliasWell",pos:[x,.41,wellZ],size:[1.45,.84,1.45]});
 }
 for(let i=0;i<6;i++) {
  const t=(i+.5)*PI/6;
  collision.push({name:name+"Apse"+i, pos:[x+radius*Math.cos(t),3.4,z-radius*Math.sin(t)],size:[.28,6.8,1.48],yaw:t});
 }
 box("stone",x,.64,z+.05,1.32,1.27,.96,name+"Altar");
 box("trim",x,1.33,z+.05,1.68,.15,1.13);
 altarFront({box,face},x,z+.541,1.28,1.23);
 for(const s of [-1,1]){
  profile("gold",x+s*.58,z+.23,[[.115,1.41],[.042,1.5],[.05,1.67],[.09,1.72]],8);
  flame(x+s*.58,1.72,z+.23,.10,.014,x+s);
 }
}

function stoneThrone({box,arch,profile,face,art,collision}) {
 const x=3.87, z=5.56;
 collision.push({name:"CatholicosThrone",pos:[x,1.81,z],size:[2.1,3.62,2.04]});
 box("stone",x,.115,z,2.24,.23,2.14);
 box("trim",x,.28,z,2.04,.11,1.94);
 box("stone",x+.29,.58,z,1.06,.56,1.36);
 box("trim",x+.22,.85,z,1.12,.14,1.42);
 box("stone",x+.746,1.45,z,.23,1.32,1.34);
 box("trim",x+.746,2.15,z,.31,.096,1.44);
 box("gold",x+.615,1.61,z,.04,.73,.065);
 box("gold",x+.615,1.73,z,.04,.063,.46);
 for (const s of [-1,1]) box("gold",x+.61,1.56,z+s*.526,.051,.86,.036);
 for (const s of [-1,1]) {
  box("trim",x+.31,1.055,z+s*.596,.88,.29,.15);
  box("gold",x+.31,1.219,z+s*.596,.91,.041,.16);
  for(const t of [-1,1]) {
   const cx=x+t*.82,cz=z+s*.82;
   box("stone",cx,1.48,cz,.29,2.32,.29);
   box("trim",cx,.47,cz,.37,.31,.37);
   box("trim",cx,1.36,cz,.34,.09,.34);
   box("trim",cx,2.68,cz,.36,.12,.36);
  }
  arch("trim",x,z+s*.82,2.73,.68,.16,.26,"x",12);
  arch("trim",x+s*.82,z,2.73,.68,.16,.26,"z",12);
 }
 box("trim",x,3.60,z,2.03,.16,2.03);
 box("gold",x,3.705,z,2.07,.055,2.07);
 box("stone",x,3.79,z,2.14,.14,2.14);
 paintedCover({face,box,profile},x,z,false);
 box("dark",x+.15,.978,z,1.08,.12,1.04);
 face("fresco",quad.map(([u,v])=>[x-.39+1.08*v,1.04,z+1.04*(u-.5)]),
  quad.map(([u,v])=>vine(u,v)),[0,1,0]);
 art.surface("throneCeiling","Catholicos throne, underside",(u,v)=>[x+(v-.5)*1.88,3.51,z+(u-.5)*1.88],[0,-1,0]);
 for(const [nx,nz] of [[1,0],[-1,0],[0,1],[0,-1]]) {
  face("fresco",quad.map(([u,v])=>[x+nx*1.02+nz*2*(u-.5),3.53+.15*v,z+nz*1.02-nx*2*(u-.5)]),
   quad.map(([u,v])=>frescoUV(Fresco.ornament,u,.025+.26*v)),[nx,0,nz]);
 }
}

function memorialSlabs({box}) {
 // The pair recalls Mariam and Otia. The location of the third slab is
 // conjectural. Leave space for verified epigraphy rather than invent text.
 const slabs = [[3.65,-8.18,1.21,2.35],[2.41,-8.18,1.06,2.03],[-3.34,-10.31,1.27,2.33]];
 for(const [x,z,w,d] of slabs) {
  box("dark",x,.026,z,w,.025,d);
  box("trim",x,.048,z,w-.052,.029,d-.052);
  for(const s of [-1,1]){
   box("dark",x+s*(w/2-.108),.064,z,.022,.005,d-.2);
   box("dark",x,.064,z+s*(d/2-.105),w-.2,.005,.022);
  }
  box("dark",x,.064,z,.065,.005,1.19);
  box("dark",x,.064,z-.24,.62,.005,.065);
  for(const s of [-1,1]) {
   box("dark",x+s*.29,.064,z-.24,.047,.005,.165);
   box("dark",x,.064,z+s*.57,.17,.005,.05);
  }
 }
 return slabs.length;
}

function sanctuaryRegisters({face,art}, az, radius, {windowHalf,windowBottom,windowSpring,paintingBase}) {
 // Looking east, John stands to the left of the opening and the Virgin to the right.
 // Each row continues around the corner between figures four and five.
 const r = radius-.032, jamb = windowHalf+.029, turn = Math.asin(5.72/r);
 const base = 3.71, front = -14.02, wall = 5.29;
 const arc = (s,t) => [s*r*Math.sin(t),az-r*Math.cos(t)];
 // Sample the vine border under the northern apostles and bare plaster
 // beside the archangel's wing for the narrow edges of the wall.
 const band = (u,v) => [(12+u*1508)/1536,1-(505-v*22)/2048];
 const plaster = (u,v) => [(10+26*u)/1536,1-(1810-510*v)/2048];
 function strip(a,b,low,high,uv,normal) {
  const points = [a,b,b,a].map(([x,z],i)=>[x,i<2?low:high,z]);
  face("registers",points,quad.map(([u,v])=>uv(u,v)),normal);
 }
 for (const s of [-1,1]) {
  const north = s<0, normal = [-s,0,0];
  const row = north ? art.register("johnAndApostles","North of apse window and north return")
                    : art.register("virginAndApostles","South of apse window and south return");
  const corner = north ? 1-640/1536 : 888/1536;
  function span(a,b,from,to) {
   strip(a,b,base,paintingBase,(u,v)=>{
    const t = from+u*(to-from);
    return row(north ? 1-t : t,v);
   },[-s,0,1]);
  }
  for (let i=0;i<24;i++) {
   const a=i/24,b=(i+1)/24;
   span(arc(s,jamb+(turn-jamb)*a),arc(s,jamb+(turn-jamb)*b),corner*a,corner*b);
  }
  // The short splay clears the projecting stone rib without cutting through a halo.
  const shoulder = [s*wall,az], end = [s*wall,front];
  const split = corner+(1-corner)/3;
  span(arc(s,turn),shoulder,corner,split);
  span(shoulder,end,split,1);
  art.surface(north?"archangelNorth":"archangelSouth","Bema wall above the apostles",(u,v)=>
   [s*wall,paintingBase+(12-paintingBase)*v,az+(front-az)*(north?1-u:u)],normal);
  // Carry the ornament around the exposed ends of the painted returns.
  strip(end,[s*5.76,front],base,12,(u,v)=>band(.26*v,u),[0,0,1]);
  strip([s*5.76,front],[s*6.18,front],8.3,12,plaster,[0,0,1]);
  strip(shoulder,[s*radius,az],paintingBase,12,plaster,[0,0,-1]);
  for (const y of [base,12]) {
   const outer = y===base ? 5.76 : 6.18;
   face("registers",quad.map(([u,v])=>[s*(wall+(outer-wall)*v),y,az+(front-az)*u]),
    quad.map(([u,v])=>plaster(v,u)),[0,y===base?-1:1,0]);
  }
  const [x,z] = arc(s,turn);
  face("registers",[[x,base,z],[s*wall,base,az],[s*5.76,base,az]],
   [plaster(0,0),plaster(0,1),plaster(1,1)],[0,-1,0]);
  // A narrow vine border follows the two jambs, leaving the window unobstructed.
  strip(arc(s,windowHalf),arc(s,jamb),windowBottom,windowSpring,(u,v)=>band(v*.24,u),[0,0,1]);
  // The angels share a continuous grey field, with their heads toward the nave.
  art.surface(north?"angelsNorth":"angelsSouth","Bema vault",(u,v)=>{
   const t = (north?u:1+u)*PI/2;
   return [-5.996*Math.cos(t),12+5.996*Math.sin(t),-17.40+3.02*v];
  },[0,-1,0],24);
 }
 for (let i=0;i<16;i++) {
  const points=quad.map(([u,v])=>{
   const t=PI*(i+u)/16, [x,z]=arc(1,(windowHalf+.029*v)*Math.cos(t));
   return [x,windowSpring+(.68+.17*v)*Math.sin(t),z];
  });
  face("registers",points,quad.map(([u,v])=>band((i+u)/64,v)),[0,0,1]);
 }
}

export function furnishSanctuary(ctx, az, radius, opening) {
 const {art,box,arch,panel} = ctx;
 sanctuaryRegisters(ctx,az,radius,opening);
 for(const s of [-1,1]){
  box("stone",s*6.1,4.15,-19.25,.68,8.3,10.5,s<0?"NorthBema":"SouthBema");
  box("trim",s*5.72,3.58,-16.03,.16,.22,4.06);
  chapel(ctx,s);
 }
 const seats = episcopalSeats(ctx,az,radius);
 altarFront(ctx,0,-18.86,2.14,1.48);
 // The closed Gospel and standing cross sit between the vigil lamps.
 box("dark",0,1.742,-19.4,.74,.12,.59);
 box("gold",0,1.81,-19.4,.08,.018,.41);
 box("gold",0,1.81,-19.46,.32,.018,.064);
 box("gold",0,1.735,-20,.47,.12,.33);
 box("gold",0,2.29,-20,.075,1.1,.071);
 box("gold",0,2.48,-20,.68,.079,.071);
 stoneThrone(ctx);
 const tombs = memorialSlabs(ctx);
 panel("window",0,6.5,23.758,1.52,4.31,"x",[0,0,-1]);
 arch("trim",0,23.68,10.05,.76,.21,.24,"x",14);
 for(const s of [-1,1]) box("trim",s*.865,8.26,23.68,.21,3.61,.23);
 box("trim",0,6.44,23.69,2.14,.16,.32);
 art.surface("samaritan","West wall, south of window",(u,v)=>[4.98-u*3.49,4.4+v*3.46,23.751],[0,0,-1]);
 return {seats:seats.length,memorial_slabs:tombs,paintings:art.report()};
}

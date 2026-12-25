// Original static interior; no runtime generation. Node.js standard library only.
// Run at the project root: node tools/build_svetitskhoveli_interior.mjs
import { mkdirSync, writeFileSync } from "node:fs";
import { carveDrum, drumSun, Fresco, JERUSALEM_Z, naveSaints, periodDecor, paintedCover } from "./svetitskhoveli_period_art.mjs";

import { sanctuaryArt, pillarCycle, furnishSanctuary } from "./svetitskhoveli_sanctuary.mjs";

import { furnishChurch } from "./svetitskhoveli_furnishings.mjs";

const WEST_DOOR_Z = 23.65;

function build(){
 const PI=Math.PI, meshes={}, collision=[], categories=["stone","trim","floor","dark","gold","paint","window","mural","history","conch","registers","sand","wax","flame","fresco","drumglazing","kankeli","wood","silver","embroidery","piers","saints"], votiveLights=[];
 const frescoPlacements = {};
 function recordFresco(subject, place) {
  if (!Object.hasOwn(Fresco, subject) || subject === "ornament") throw Error("Unknown figure: " + subject);
  if (Object.hasOwn(frescoPlacements, subject)) throw Error("Repeated fresco artwork: " + subject);
  frescoPlacements[subject] = place;
  return Fresco[subject];
 }
 const fmt=v=>Math.abs(v)<.000001?"0":Number(v.toFixed(5)).toString(), sub=(a,b)=>a.map((v,i)=>v-b[i]), cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]], dot=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0);
 const meshKeys = [...categories, "beam"];
 for(const k of meshKeys)meshes[k]={v:[],uv:[],n:[],f:[],vm:new Map(),um:new Map(),nm:new Map(),tri:0};
 function idx(a,map,values){const key=values.map(fmt).join(" ");if(!map.has(key)){map.set(key,a.length+1);a.push(key)}return map.get(key)}
 function face(k,p,uv=null,wanted=null){
  let n=cross(sub(p[1],p[0]),sub(p[2],p[0])),l=Math.hypot(...n);if(l<1e-7)throw Error("degenerate "+k);
  n=n.map(v=>v/l);if(wanted&&dot(n,wanted)<0){p=[...p].reverse();if(uv)uv=[...uv].reverse();n=n.map(v=>-v)}
  const m=meshes[k],ni=idx(m.n,m.nm,n),axes=Math.abs(n[1])>.6?[0,2]:Math.abs(n[0])>Math.abs(n[2])?[2,1]:[0,1],scale=k==="floor"?1.9:2.7;
  const ids=p.map((v,i)=>`${idx(m.v,m.vm,v)}/${idx(m.uv,m.um,uv?uv[i]:[v[axes[0]]/scale,v[axes[1]]/scale])}/${ni}`);
  for(let i=1;i<ids.length-1;i++){m.f.push(`f ${ids[0]} ${ids[i]} ${ids[i+1]}`);m.tri++}
 }
 function box(k,x,y,z,w,h,d,name=""){
  const a=x-w/2,b=x+w/2,c=y-h/2,e=y+h/2,f=z-d/2,g=z+d/2;
  face(k,[[a,c,f],[a,c,g],[a,e,g],[a,e,f]],null,[-1,0,0]);face(k,[[b,c,f],[b,e,f],[b,e,g],[b,c,g]],null,[1,0,0]);
  face(k,[[a,c,f],[b,c,f],[b,c,g],[a,c,g]],null,[0,-1,0]);face(k,[[a,e,f],[a,e,g],[b,e,g],[b,e,f]],null,[0,1,0]);
  face(k,[[a,c,f],[a,e,f],[b,e,f],[b,c,f]],null,[0,0,-1]);face(k,[[a,c,g],[b,c,g],[b,e,g],[a,e,g]],null,[0,0,1]);
  if(name)collision.push({name,pos:[x,y,z],size:[w,h,d]});
 }
 function cylinder(k,x,y,z,r0,r1,h,n=8){const low=[],high=[];for(let i=0;i<n;i++){const t=i*2*PI/n;low.push([x+r0*Math.cos(t),y-h/2,z+r0*Math.sin(t)]);high.push([x+r1*Math.cos(t),y+h/2,z+r1*Math.sin(t)])}for(let i=0;i<n;i++){const j=(i+1)%n,t=(i+.5)*2*PI/n;face(k,[low[i],low[j],high[j],high[i]],null,[Math.cos(t),0,Math.sin(t)])}face(k,low,null,[0,-1,0]);face(k,high,null,[0,1,0])}
 function profile(k, x, z, sections, sides = 16, oval = 1) {
  // An open lathed profile: consecutive radius/height rings form the foot,
  // stem and tray, including the inner lip crossing down below the sand.
  const point = ([radius, height], angle) => [
   x + radius * oval * Math.cos(angle), height, z + radius * Math.sin(angle)
  ];
  for (let j = 0; j < sections.length - 1; j++) {
   const low = sections[j], high = sections[j + 1];
   for (let i = 0; i < sides; i++) {
    const a = i * 2 * PI / sides, b = (i + 1) * 2 * PI / sides;
    face(k, [point(low, b), point(low, a), point(high, a), point(high, b)]);
   }
  }
 }
 function candle(x, y, z, height, radius, lit, lean, phase) {
  const sides = 6;
  const topX = x + lean;
  // Uneven rolled wax around a shallow hollow. UV.y carries height for the
  // translucent warm tip, with negative UV.x reserved for spent tapers.
  const wax = [[1.11, 0], [.97, .17], [.89, .85], [1.02, 1], [.51, .98]];
  const point = (ring, i) => {
   const [r, t] = wax[ring], angle = i * 2 * PI / sides;
   const ridge = ring === 3 ? radius * (.16 + .28 * Math.sin(phase * 27 + angle * 2)) : 0;
   return [x + lean*t + radius*r*Math.cos(angle), y + height*t + ridge, z + radius*r*Math.sin(angle)];
  };
  const uv = ring => [lit ? Math.abs(phase) : -1, wax[ring][1]];
  for (let j = 0; j < wax.length - 1; j++) {
   for (let i = 0; i < sides; i++) {
    face("wax", [point(j, i+1), point(j, i), point(j+1, i), point(j+1, i+1)],
     [uv(j), uv(j), uv(j+1), uv(j+1)]);
   }
  }
  const top = wax.length - 1;
  face("wax", Array.from({length: sides}, (_, i) => point(top, i)),
   Array(sides).fill(uv(top)), [0, 1, 0]);
  cylinder("dark", topX, y + height + .003, z, .0025, .002, .017, 4);
  if (lit) flame(topX, y + height + .009, z, .042 + radius * .8, lean * .27, phase);
 }
 function flame(x, y, z, height, lean, phase) {
  // A solid teardrop in the round. Each wick keeps its own flicker phase.
  const width = height * .175, sides = 5;
  const point = ([r, h], i) => [
   x + lean*h + r*width*Math.cos(i*2*PI/sides),
   y + height*h, z + r*width*Math.sin(i*2*PI/sides)
  ];
  const rings = [[.24, 0], [1, .24], [.65, .58]];
  for (let i = 0; i < sides; i++) {
   for (let j = 1; j < rings.length; j++) {
    const a = rings[j-1], b = rings[j];
    face("flame", [point(a,i+1), point(a,i), point(b,i), point(b,i+1)],
     [[phase,a[1]], [phase,a[1]], [phase,b[1]], [phase,b[1]]]);
   }
   face("flame", [point(rings[2],i+1), point(rings[2],i), point([0,1],0)],
    [[phase,.58], [phase,.58], [phase,1]]);
  }
  // One depth-tested halo per flame, batched together with the fire mesh.
  // Match the .115 m radius in beeswax_flame.gdshader.
  // V in [2,3] distinguishes these corners from the flame's V in [0,1].
  const size = .115, cy = y + .38*height;
  face("flame", [[x-size,cy-size,z], [x+size,cy-size,z], [x+size,cy+size,z], [x-size,cy+size,z]],
   [[0,2], [1,2], [1,3], [0,3]]);
 }
 function votiveStand(name, x, z, oval, yaw, count) {
  profile("dark", x, z, [[.30, .015], [.30, .06], [.23, .14], [.13, .16], [.09, .23]]);
  profile("gold", x, z, [[.088, .15], [.063, .31], [.049, .81], [.09, .86],
   [.18, .92], [.47, .93], [.51, .944], [.535, .96], [.53, .974], [.53, 1.057],
   [.554, 1.074], [.555, 1.087], [.543, 1.095], [.522, 1.095], [.512, 1.086],
   [.512, 1.025]], 32, oval);
  // Visible sand below the lip. An off-centre fan avoids a perfectly flat disc.
  const sandPoint = (angle) => [
   x + .511 * oval * Math.cos(angle), 1.049 + .004 * Math.sin(3 * angle), z + .511 * Math.sin(angle)
  ];
  const sandUV = p => [(p[0] - x) * .92 + yaw, (p[2] - z) * .92 + .29];
  for (let i = 0; i < 24; i++) {
   const tri = [[x - .09, 1.064, z + .04], sandPoint(i * 2 * PI / 24), sandPoint((i + 1) * 2 * PI / 24)];
   face("sand", tri, tri.map(sandUV), [0, 1, 0]);
  }
  for (let i = 0; i < count; i++) {
   const angle = i * 2.399963 + yaw;
   const radius = .405 * Math.sqrt((i + .52) / count);
   const height = .105 + (i * 37 % 23) * .010;
   const lit = i % 7 !== 4;
   candle(x + oval * radius * Math.cos(angle), 1.045, z + radius * Math.sin(angle),
    lit ? height : height * .35, .0095 + i % 3 * .0017, lit, (i % 5 - 2) * .007, (i + 2 * yaw) * .07);
  }
  // Raised cross studs are modeled into the bronze fascia where visitors see it.
  for (const side of [-1, 1]) {
   for (const [dx, dy] of [[0, 0], [0, -.022], [0, .022], [-.022, 0], [.022, 0]]) {
    const zz = z + side * .529;
    box("gold", x + dx, 1.015 + dy, zz, .015, .015, .012);
   }
  }
  collision.push({name, pos: [x, .55, z], size: [1.10 * oval, 1.10, 1.10]});
  votiveLights.push([name, [x, 1.36, z], [1, .61, .29], .93, 3.56]);
 }
 function arch(k,cx,cz,spring,r,t,d,axis="x",n=16){
  const P=(rad,a,v)=>axis==="x"?[cx+rad*Math.cos(a),spring+rad*Math.sin(a),cz+v]:[cx+v,spring+rad*Math.sin(a),cz+rad*Math.cos(a)];
  for(let i=0;i<n;i++){const a=i*PI/n,b=(i+1)*PI/n,m=(a+b)/2;let p=P(r,a,-d/2),q=P(r,b,-d/2),s=P(r+t,a,-d/2),u=P(r+t,b,-d/2),p2=P(r,a,d/2),q2=P(r,b,d/2),s2=P(r+t,a,d/2),u2=P(r+t,b,d/2);
   face(k,[p,s,u,q],null,axis==="x"?[0,0,-1]:[-1,0,0]);face(k,[p2,q2,u2,s2],null,axis==="x"?[0,0,1]:[1,0,0]);face(k,[p,q,q2,p2],null,axis==="x"?[-Math.cos(m),-Math.sin(m),0]:[0,-Math.sin(m),-Math.cos(m)]);face(k,[s,s2,u2,u],null,axis==="x"?[Math.cos(m),Math.sin(m),0]:[0,Math.sin(m),Math.cos(m)])}
 }
 function vault(cx, z0, z1, spring, radius, segments = 24) {
  // Leave a small reveal behind the carved archivolts.
  const stoneRadius = radius + .057;
  const point = (angle, z) => [cx + stoneRadius * Math.cos(angle), spring + stoneRadius * Math.sin(angle), z];
  const uv = (angle, z) => [stoneRadius * angle / 2.7, z / 2.7];
  for (let i = 0; i < segments; i++) {
   const a = i * PI / segments, b = (i + 1) * PI / segments, mid = (a + b) * .5;
   const corners = [[a, z0], [b, z0], [b, z1], [a, z1]];
   face("stone", corners.map(([angle, z]) => point(angle, z)),
    corners.map(([angle, z]) => uv(angle, z)), [-Math.cos(mid), -Math.sin(mid), 0]);
  }
 }
 function panel(k,cx,y,cz,w,h,axis,normal){
  const P=(u,v)=>axis==="x"?[cx+u,y+v,cz]:[cx,y+v,cz+u];const uv=(u,v)=>[u/w+.5,v/h];
  const spring=h-w/2;
  let a=[[-w/2,0],[w/2,0],[w/2,spring],[-w/2,spring]];
  face(k,a.map(([u,v])=>P(u,v)),a.map(([u,v])=>uv(u,v)),normal);
  for(let i=0;i<12;i++){const t=i*PI/12,b=(i+1)*PI/12,q=[[0,spring],[w/2*Math.cos(t),spring+w/2*Math.sin(t)],[w/2*Math.cos(b),spring+w/2*Math.sin(b)]];face(k,q.map(([u,v])=>P(u,v)),q.map(([u,v])=>uv(u,v)),normal)}
 }
 // Staggered worn limestone flags. The collision floor stays flat.
 box("stone",0,-.24,-.5,24.7,.48,49.4,"Floor");
 for (let row = 0; row < 37; row++) {
  const z = -24.5 + row * 1.30, shift = row % 2 * .63;
  for (let col = -1; col < 20; col++) {
   const x = -12 + col * 1.27 + shift;
   const left = Math.max(-12, x + .012), right = Math.min(12, x + 1.258);
   if (right - left < .06) continue;
   const level = .011 + (col * col + row * 3) % 5 * .001;
   const offset = (col * 13 + row * 5) % 17 * .143;
   const flag = [[left,level,z+.013], [right,level,z+.013],
    [right,level,z+1.281], [left,level,z+1.281]];
   face("floor", flag, flag.map(v => [v[0] / 2.3 + offset, v[2] / 2.3 - offset]), [0,1,0]);
  }
 }
 for(const side of [-1,1]){
  box("stone",side*12.15,6.3,-.5,.65,12.6,49,side<0?"NorthWall":"SouthWall");
  box("trim",side*11.75,.32,-.5,.2,.64,48.5);box("trim",side*11.73,6.85,-.5,.25,.25,48.5);
  // Overlap the aisle vaults at the outer face of the clerestory.
  box("stone",side*6.45,11.05,14,.55,5.7,20);box("stone",side*6.45,11.05,-13,.55,5.7,10);
  box("trim",side*6.13,12.1,14,.18,.22,20);box("trim",side*6.13,12.1,-13,.18,.22,10);
  vault(side*9.2,-24,-8,7.15,2.72,16);vault(side*9.2,4,23.6,7.15,2.72,16);
  // The lower pair on the south transept frames the zodiac below the sill.
  const crossingWindows = side > 0 ? [-3.7,-.3] : [-2];
  for(const z of [-18,-11,...crossingWindows,7,16,21]){
   const sx=side*11.77;
   panel("window",sx-side*.02,7.05,z,1.28,2.9,"z",[-side,0,0]);arch("trim",sx-side*.12,z,9.31,.64,.17,.23,"z",10);
   for(const dz of [-.75,.75])box("trim",sx-side*.12,8.18,z+dz,.23,2.25,.18);
  }
  for (const z of [-13, 9, 17]) {
   panel("window", side*6.13, 10.15, z, 1.08, 2.59, "z", [-side,0,0]);
   arch("trim", side*6.03, z, 12.2, .54, .14, .2, "z", 10);
   for (const offset of [-.61, .61]) box("trim", side*6.04, 11.17, z+offset, .27, 2.06, .14);
   box("trim", side*6.05, 10.07, z, .29, .16, 1.47);
  }
 }
 box("stone",0,8.5,24.12,24.8,17,.65,"WestWall");box("stone",0,8.5,-25.12,24.8,17,.65,"EastWall");
 // Match the arch and paired timber leaves at the back of the western porch.
 const doorRadius = 1.68, doorSpring = 2.35;
 panel("dark", 0, .025, WEST_DOOR_Z + .075, 2 * doorRadius,
  doorSpring + doorRadius - .025, "x", [0, 0, -1]);
 arch("trim", 0, WEST_DOOR_Z, doorSpring, doorRadius, .26, .33, "x", 16);
 for (const side of [-1, 1]) {
  box("trim", side * (doorRadius + .13), doorSpring / 2, WEST_DOOR_Z, .26, doorSpring, .33);
  for (const y of [.52, 1.87]) box("dark", side * .85, y, WEST_DOOR_Z - .052, 1.43, .077, .07);
  box("gold", side * .18, 1.38, WEST_DOOR_Z - .088, .065, .135, .065);
 }
 const plankTop = x => doorSpring + Math.sqrt(doorRadius ** 2 - x ** 2);
 for (let i = 0; i < 12; i++) {
  const width = 2 * doorRadius / 12;
  const left = i * width - doorRadius + .011, right = left + width - .022;
  face("dark", [[left, .036, WEST_DOOR_Z], [right, .036, WEST_DOOR_Z],
   [right, plankTop(right), WEST_DOOR_Z], [left, plankTop(left), WEST_DOOR_Z]], null, [0, 0, -1]);
 }
 box("trim", 0, .022, WEST_DOOR_Z - .16, 3.40, .044, .47);
 // Four dome piers plus two western nave piers, capitals and carved ribs.
 for(const z of [-8,4,14])for(const s of [-1,1]){
  const x=s*6,id=(s<0?"N":"S")+"_"+(z+8);
  box("trim",x,.23,z,2.05,.46,2.05,"Pier_"+id);box("stone",x,5.85,z,1.48,10.9,1.48,"Shaft_"+id);
  for(const dx of [-.52,.52])for(const dz of [-.52,.52])cylinder("trim",x+dx,5.9,z+dz,.31,.31,10.5,8);
  box("trim",x,1.02,z,1.82,.25,1.82);box("trim",x,11.15,z,1.82,.3,1.82);box("trim",x,11.62,z,2.05,.3,2.05);box("stone",x,11.92,z,2.15,.3,2.15);
 }
 for(const z of [-18,-8,4,14,23.4]){arch("stone",0,z,12,6,.72,.85,"x",24);arch("trim",0,z-.49,12,6,.22,.15,"x",16);arch("trim",0,z+.49,12,6,.22,.15,"x",16)}
 vault(0,-18,-8,12,6,32);vault(0,4,23.6,12,6,36);
 for(const x of [-6,6]){
  arch("stone",x,-2,12,6,.7,.84,"z",24);arch("trim",x+(x<0?.48:-.48),-2,12,6,.23,.15,"z",16);
  for(const [z,r] of [[9,5],[18.8,4.4],[-13,4.4]]){
   arch("stone",x,z,6.9,r,.55,.64,"z",16);
   // Give the painted north archivolt a continuous stone backing.
   const painted = x<0 && z===9;
   arch("trim",x+(x<0 ? .4 : -.4),z,6.9,r,painted ? .55 : .16,.13,"z",painted ? 16 : 12);
  }
 }
 for(const s of [-1,1]){
  for(let i=0;i<20;i++){const a=i*PI/20,b=(i+1)*PI/20,P=(x,t)=>[x,12+6*Math.sin(t),-2+6*Math.cos(t)];face("stone",[P(s*6,a),P(s*11.83,a),P(s*11.83,b),P(s*6,b)],null,[0,-Math.sin((a+b)/2),-Math.cos((a+b)/2)])}
  box("stone",s*11.97,14.65,-2,.55,6.9,12.1);arch("trim",s*11.66,-2,12,6,.22,.2,"z",16);panel("window",s*11.65,12.45,-2,1.5,3.4,"z",[-s,0,0]);
  for (const z of [-8,4]) {
   box("stone",s*9.2,12.5,z,5.6,5.1,.45);
   // Fill the shoulders between each aisle vault and the crossing wall above it.
   for (const side of [-1,1]) for (let i = 0; i < 16; i++) {
    const a = i * PI / 16, b = (i + 1) * PI / 16, wallZ = z + side * .02;
    const x0 = s * 9.2 + 2.72 * Math.cos(a), x1 = s * 9.2 + 2.72 * Math.cos(b);
    face("stone", [[x0,7.15 + 2.72 * Math.sin(a),wallZ], [x1,7.15 + 2.72 * Math.sin(b),wallZ],
     [x1,10.04,wallZ], [x0,10.04,wallZ]], null, [0,0,side]);
   }
  }
 }
 // Close the masonry above the four crossing arches up to the dome base.
 for (const axis of ["x", "z"]) for (const side of [-1, 1]) {
  const edge = axis === "x" ? -2 + side * 6 : side * 6;
  const normal = axis === "x" ? [0, 0, -side] : [-side, 0, 0];
  const point = (u, y) => axis === "x" ? [u, y, edge] : [edge, y, -2 + u];
  for (let i = 0; i < 24; i++) {
   const a = PI * i / 24, b = PI * (i + 1) / 24;
   const u = 6 * Math.cos(a), v = 6 * Math.cos(b);
   face("stone", [point(u, 12 + 6 * Math.sin(a)), point(v, 12 + 6 * Math.sin(b)),
    point(v, 18.04), point(u, 18.04)], null, normal);
  }
 }
 // Limestone pendentives and drum with twelve recessed openings below the painted dome.
 const N=48,CZ=-2,ring=(r,y,t)=>[r*Math.cos(t),y,CZ+r*Math.sin(t)];
 const art = sanctuaryArt(face);
 const domeUV = art.register("pantocrator","Crossing dome, Evangelist symbols and cherubs on fiery wheels");
 // Blend plan radius with distance along the meridian so the steep outer
 // rings have room for the wheels. The top of the painting faces west (+Z).
 const domePointUV = (angle, height) => {
  const radius = .25 * (Math.cos(height) + 1 - 2 * height / PI);
  return domeUV(.5 + radius * Math.cos(angle), .5 + radius * Math.sin(angle));
 };
 for(let i=0;i<N;i++){
  const a=i*2*PI/N,b=(i+1)*2*PI/N,m=(a+b)/2,sq=t=>6/Math.max(Math.abs(Math.cos(t)),Math.abs(Math.sin(t)));
  const u = a * 5.8 / 2.7, next = b * 5.8 / 2.7, rise = (20 - 17.9) / 2.7;
  face("stone", [ring(sq(a),17.9,a),ring(sq(b),17.9,b),ring(5.8,20,b),ring(5.8,20,a)],
   [[u, 0], [next, 0], [next, rise], [u, rise]], [-Math.cos(m),-.5,-Math.sin(m)]);
  face("trim",[ring(5.77,19.9,a),ring(5.77,19.9,b),ring(5.77,20.22,b),ring(5.77,20.22,a)],null,[-Math.cos(m),0,-Math.sin(m)]);
  face("gold",[ring(5.74,25.71,a),ring(5.74,25.71,b),ring(5.74,25.83,b),ring(5.74,25.83,a)],null,[-Math.cos(m),0,-Math.sin(m)]);
  for (let j = 0; j < 10; j++) {
   const t0 = j * PI / 20, t1 = (j + 1) * PI / 20;
   const p = (t, h) => ring(5.8 * Math.cos(h), 26 + 4.8 * Math.sin(h), t);
   const normal = [-Math.cos(m)*Math.cos(t0),-Math.sin(t1),-Math.sin(m)*Math.cos(t0)];
   const points = [p(a,t0), p(b,t0)];
   const uv = [domePointUV(a,t0), domePointUV(b,t0)];
   if (j === 9) {
    points.push([0, 30.8, CZ]);
    uv.push(domeUV(.5,.5));
   } else {
    points.push(p(b,t1), p(a,t1));
    uv.push(domePointUV(b,t1), domePointUV(a,t1));
   }
   face("mural", points, uv, normal);
  }
 }
 carveDrum(face);
 for (const side of [-1, 1]) {
  box("stone", side * 6.11, 12.26, -8.10, .62, 1.82, 1.02);
  box("stone", side * 6.11, 12.23, 4.10, .62, 1.82, 1.02);
  box("stone", side * 6.22, 11.18, -18.13, .52, 5.55, 1.70);
 }
 // Deep apse, with a recessed daylight opening under a mural curved onto the conch.
 const az = -18, ar = 6;
 const ap = (radius, y, t) => [radius * Math.cos(t), y, az - radius * Math.sin(t)];
 const inward = t => [-Math.cos(t), 0, Math.sin(t)];
 const paintingBase = 7.33;
 const windowHalf = .114, windowBottom = 3.85, windowSpring = 6.43;
 const windowAngle = PI / 2;
 const windowT = angle => windowAngle + windowHalf * Math.cos(angle);
 const windowY = angle => windowSpring + .68 * Math.sin(angle);
 const windowStart = windowAngle - windowHalf, windowEnd = windowAngle + windowHalf;
 for (let i = 0; i < 16; i++) {
  for (const [start, end] of [[0, windowStart], [windowEnd, PI]]) {
   const a = start + (end - start) * i / 16, b = start + (end - start) * (i + 1) / 16;
   face("stone", [ap(ar, 0, a), ap(ar, 0, b), ap(ar, paintingBase, b), ap(ar, paintingBase, a)],
    null, inward((a + b) / 2));
  }
  const a = PI * (i + 1) / 16, b = PI * i / 16;
  const t0 = windowT(a), t1 = windowT(b), y0 = windowY(a), y1 = windowY(b);
  face("stone", [ap(ar, y0, t0), ap(ar, y1, t1), ap(ar, paintingBase, t1), ap(ar, paintingBase, t0)], null, [0,0,1]);
  face("stone", [ap(ar, 0, t0), ap(ar, 0, t1), ap(ar, windowBottom, t1), ap(ar, windowBottom, t0)], null, [0,0,1]);
  face("trim", [ap(ar+.34, y0, t0), ap(ar+.34, y1, t1), ap(ar, y1, t1), ap(ar, y0, t0)], null, [0,-1,0]);
 }
 for (const t of [windowStart, windowEnd]) {
  face("trim", [ap(ar, windowBottom, t), ap(ar+.34, windowBottom, t),
   ap(ar+.34, windowSpring, t), ap(ar, windowSpring, t)], null, t < windowAngle ? [-1,0,0] : [1,0,0]);
 }
 panel("window", 0, windowBottom, -24.33, 1.50, 3.32, "x", [0,0,1]);
 box("trim", 0, windowBottom-.06, -24.13, 1.65, .12, .61);
 // Paint the masonry itself, matching the window vertices at the lower seam.
 // Project from the central aisle so the round halo stays round across
 // the quarter sphere. Bake the projection into UVs, independent of play camera.
 const christ = art.register("enthroned","Sanctuary conch and upper apse");
 const eyeY = 2.4, eyeZ = -5;
 const base = Math.atan2(paintingBase-eyeY,eyeZ-az+ar);
 const crown = Math.atan2(12+ar-eyeY,eyeZ-az);
 const pitch = (base+crown)/2;
 const span = 2*Math.tan((crown-base)/2);
 const cuts = [];
 for (let i=0; i<16; i++) {
  cuts.push(windowStart*i/16,windowT(PI-i*PI/16),windowEnd+(PI-windowEnd)*i/16);
 }
 cuts.push(PI);
 cuts.sort((a,b)=>a-b);
 const conchRing = (angle,row) => {
  const h = Math.max(row,0)*PI/24;
  const y = row<0 ? paintingBase : 12+ar*Math.sin(h);
  const point = ap(ar*Math.cos(h),y,angle);
  const [x,,z] = point;
  const depth = (y-eyeY)*Math.sin(pitch)+(eyeZ-z)*Math.cos(pitch);
  const horizontal = x/(1.5*span*depth);
  // Open the outer shoulders to include the angel ranks. Keep the painted
  // baseline on the curved masonry immediately above the window.
  const u = .5+horizontal+Math.cos(angle)**4*(.495*x/ar-horizontal);
  const v = row<0 ? .005 : .5+(.995/span)*Math.tan(Math.atan2(y-eyeY,eyeZ-z)-pitch);
  return [point,christ(u,v)];
 };
 for (let i=1; i<cuts.length; i++) {
  const a=cuts[i-1], b=cuts[i];
  for (let row=-1; row<12; row++) {
   const patch = [conchRing(a,row),conchRing(b,row),conchRing(b,row+1)];
   if (row<11) patch.push(conchRing(a,row+1));
   face("conch",patch.map(p=>p[0]),patch.map(p=>p[1]),inward((a+b)/2));
  }
 }
 // The original icon sheet still supplies the templon and canopy trim.
 const iconUV = (slot, u, v) => [
  (slot % 8 + .012 + .976 * u) / 8,
  1 - (Math.floor(slot / 8) + .988 - .976 * v) / 5
 ];

 function flatIcon(slot, x, y, z, width, height) {
  const quad = [[0,0], [1,0], [1,1], [0,1]];
  face("paint", quad.map(([u,v]) => [x + (u - .5) * width,y + v * height,z]),
   quad.map(([u,v]) => iconUV(slot,u,v)), [0,0,1]);
 }

 // Low stone chancel barrier. The gaps between the columns expose the altar.
 const screenZ = -14;
 box("trim", 0,.10,-18.1,11.5,.20,9.7);
 box("trim", 0,.068,-13.67,11.55,.13,.47);
 for (const side of [-1,1]) {
  box("stone", side*3.38,.40,screenZ,4.83,.71,.34, side < 0 ? "TemplonLeft" : "TemplonRight");
  box("trim", side*3.38,.15,screenZ,4.86,.11,.40);
  box("trim", side*3.38,.76,screenZ,4.86,.12,.42);
  for (const x of [.96,3.24,5.68]) {
   box("trim", side*x,.83,screenZ,.29,.12,.31);
   profile("trim", side*x,screenZ,[[.132,.87],[.116,.94],[.085,1.02],
    [.078,1.57],[.115,1.69],[.139,1.73]], 12);
   box("trim", side*x,1.78,screenZ,.28,.13,.32);
  }
  // Recessed bays and a small low-relief rosette cut into each stone slab.
  for (const x of [1.55,2.65,3.81,4.99]) {
   const xx = side * x;
   for (const y of [.24,.65]) box("trim",xx,y,-13.819,.93,.04,.045);
   for (const offset of [-.448,.448]) box("trim",xx+offset,.445,-13.819,.034,.39,.048);
   for (let i = 0; i < 24; i++) {
    const a = i * PI / 12, b = (i + 1) * PI / 12;
    const edge = (t, offset) => {
     const radius = .13 + .037 * Math.cos(4 * t) + offset;
     return [xx + radius*Math.cos(t), .445 + radius*Math.sin(t), -13.815];
    };
    face("trim", [edge(a,0), edge(b,0), edge(b,.018), edge(a,.018)], null, [0,0,1]);
   }
  }
 }
 // Painted epistyle: centered Deesis, then the Twelve Apostles outwards.
 box("stone", 0,2.00,screenZ,11.65,.33,.35,"TemplonBeam");
 box("trim", 0,1.842,screenZ,11.73,.072,.42);
 box("trim", 0,2.19,screenZ,11.73,.085,.43);
 const templonRow = [7,6,5,4,3,2,0, -1, 1,8,9,10,11,12,13];
 templonRow.forEach((slot, index) => {
  const x = (index - 7) * .744;
  flatIcon(slot === -1 ? 36 : 22 + slot, x,1.875,-13.821,.34,.256);
 });

 // Closed low royal doors retain the sanctuary boundary during exploration.
 for (const [side, annunciation, hierarch] of [[-1,18,20],[1,19,21]]) {
  const x = side * .462;
  box("dark",x,.60,screenZ,.907,1.11,.19);
  box("trim",x,.153,-13.884,.81,.065,.07);
  box("trim",x,1.172,-13.884,.91,.091,.09);
  for (const offset of [-.405,.405]) box("dark",x+offset,.65,-13.89,.069,.99,.10);
  for (const y of [.26,.59,1.092]) box("gold",x,y,-13.886,.746,.035,.018);
  flatIcon(annunciation,x,.607,-13.895,.66,.466);
  flatIcon(hierarch,x,.272,-13.895,.39,.303);
  box("gold",side*.06,.61,-13.874,.048,.07,.04);
 }
 collision.push({name:"RoyalDoors", pos:[0,.61,screenZ], size:[1.91,1.21,.33]});
 box("stone",0,.9,-19.6,2.2,1.32,1.45,"Altar");
 box("trim",0,1.59,-19.6,2.5,.18,1.67);
 for (const [x, z, width, depth] of [[-3.55,9.3,1.20,2.12],[3.55,11.2,1.12,1.92],[-3.55,17.3,1.13,2.02],[3.55,18.1,1.25,2.19]]) {
  box("trim",x,.027,z,width,.036,depth);
  box("dark",x,.046,z,.026,.006,1.21);
  box("dark",x,.047,z-.22,.51,.006,.027);
 }
 votiveStand("WestVotiveSandTray", -4.27, 15.62, 1.24, .31, 22);
 votiveStand("EastVotiveSandTray", 4.4, -10.75, 1.17, 1.79, 18);
 votiveStand("AisleVotiveSandTray", 8.13, 5.2, 1.0, 2.53, 13);

 // A small hanging oil lamp leaves the dome and the apse in clear view.
 const lampX = -2.35, lampZ = -12.4;
 profile("gold",lampX,lampZ,[[.035,4.72],[.22,4.80],[.28,4.93],[.28,5.0],[.22,5.0]],16);
 cylinder("dark",lampX,4.94,lampZ,.19,.216,.045,12);
 for (const side of [-1, 1]) {
  const foot = lampX + side * .20, head = lampX + side * .014;
  face("dark", [[foot-.009, 4.99, lampZ], [foot+.009, 4.99, lampZ],
   [head+.009, 6.86, lampZ], [head-.009, 6.86, lampZ]], null, [0,0,1]);
 }
 cylinder("dark",lampX,12.06,lampZ,.012,.012,10.42,5);
 flame(lampX, 4.97, lampZ, .09, .007, .64);
 box("gold",0,8.7,23.55,.23,2.3,.13);
 box("gold",0,9.05,23.55,1.42,.23,.13);
 for(let i=0;i<12;i++){const a=(i+.5)*PI/12;collision.push({name:"Apse_"+i,pos:[ar*Math.cos(a),4,az-ar*Math.sin(a)],size:[.48,8,1.60],yaw:a})}
 // The south side door has square timber leaves inside a stone arch.
 const southDoorZ = 7;
 panel("trim",11.62,.02,southDoorZ,1.80,2.94,"z",[-1,0,0]);
 arch("trim",11.56,southDoorZ,2.06,.90,.19,.24,"z",12);
 for (const side of [-1,1]) {
  box("trim",11.56,1.04,southDoorZ + side * .99,.24,2.08,.19);
  box("dark",11.54,1.11,southDoorZ + side * .39,.09,2.17,.76);
  for (const y of [.50,1.78]) box("dark",11.48,y,southDoorZ + side * .47,.045,.053,.54);
  box("gold",11.46,1.08,southDoorZ + side * .10,.041,.105,.045);
 }
 box("trim",11.51,2.23,southDoorZ,.22,.12,1.67);
 box("trim",11.39,.023,southDoorZ,.60,.046,2.10);
 // Late-17th-century Life-Giving Pillar shrine on the south side of the nave.
 const shrineX = 4.65, shrineZ = 8.4, width = 2.74;
 box("trim",shrineX,.11,shrineZ,3.02,.22,3.02);
 box("stone",shrineX,1.55,shrineZ,width,2.70,width,"LifeGivingPillar");
 box("trim",shrineX,2.91,shrineZ,2.83,.13,2.83);
 pillarCycle(art,shrineX,shrineZ,width);
 for (const dx of [-1.19,1.19]) for (const dz of [-1.19,1.19]) {
  box("trim",shrineX+dx,3.72,shrineZ+dz,.35,1.59,.35);
  box("trim",shrineX+dx,4.43,shrineZ+dz,.45,.16,.45);
 }
 for (const side of [-1,1]) {
  arch("trim",shrineX,shrineZ+side*1.19,4.35,1.01,.18,.31,"x",12);
  arch("trim",shrineX+side*1.19,shrineZ,4.35,1.01,.18,.31,"z",12);
 }
 box("trim",shrineX,5.56,shrineZ,2.96,.21,2.96);
 box("stone",shrineX,5.72,shrineZ,3.05,.12,3.05);
 paintedCover({face,box,profile,recordFresco},shrineX,shrineZ,true);
 // Keep the painted border on the canopy's cornice.
 for (const [nx,nz] of [[1,0],[-1,0],[0,1],[0,-1]]) {
  const cx = shrineX + 1.484 * nx, cz = shrineZ + 1.484 * nz;
  const quad = [[0,0],[1,0],[1,1],[0,1]];
  face("paint", quad.map(([u,v]) => [cx + nz * 2.94 * (u-.5), 5.46 + v * .20, cz - nx * 2.94 * (u-.5)]),
   quad.map(([u,v]) => iconUV(37,u,v)), [nx,0,nz]);
 }
 const crossing = periodDecor({face, box, arch, cylinder, profile, candle, flame, collision, recordFresco, art});
 const interpretive_saints = naveSaints(face);
 const sanctuary = furnishSanctuary({face,box,arch,profile,flame,panel,collision,art},az,ar,
  {windowHalf,windowBottom,windowSpring,paintingBase});
 furnishChurch({face, box, profile, cylinder, flame, candle, collision});
 // Three soft-edged ribbons give each shaft depth from every horizontal angle.
 for (let i = 0; i < 3; i++) {
  const angle = i * PI / 3;
  const point = (width, distance) => [width * Math.cos(angle), .77 * width * Math.sin(angle), distance];
  face("beam", [point(-.51, -12.20), point(.51, -12.20), point(1.29, 12.20), point(-1.29, 12.20)],
   [[0, 0], [1, 0], [1, 1], [0, 1]]);
 }
 const out={},report={scope:"Late-17th-century Living Fresco interior",triangles:{},collision_shapes:collision.length,votive_trays:votiveLights.length,drum_daylight_shafts:drumSun.length, figurative_registers:frescoPlacements, crossing, interpretive_saints, sanctuary};
 for(const k of meshKeys){const m=meshes[k];out[k+".obj"]=["# The Mountain Remembers, original interior: "+k,...m.v.map(s=>"v "+s),...m.uv.map(s=>"vt "+s),...m.n.map(s=>"vn "+s),"s off",...m.f].join("\n")+"\n";report.triangles[k]=m.tri}
 if (Object.keys(frescoPlacements).length !== Object.keys(Fresco).length - 1) throw Error("Unmapped fresco artwork");
 report.total_triangles=Object.values(report.triangles).reduce((a,b)=>a+b,0);return {out,collision,report,categories,votiveLights}
}
function makeScene(b,dir){
 const numbers = array => array.map(x => Number(x.toFixed(5))).join(", ");
 const v = array => `Vector3(${numbers(array)})`;
 // TSCN writes the three rows before the translation.
 const transform = array => `Transform3D(${numbers([0,3,6,1,4,7,2,5,8,9,10,11].map(i => array[i]))})`;
 const mats = {
  dark:'albedo_color = Color(0.265, 0.183, 0.137, 1)',
  wood:'albedo_color = Color(0.47, 0.296, 0.185, 1)\nemission_enabled = true\nemission = Color(0.11, 0.058, 0.021, 1)',
  silver:'albedo_color = Color(0.93, 0.88, 0.758, 1)\nmetallic = 0.31\nmetallic_specular = 0.62\nemission_enabled = true\nemission = Color(0.22, 0.202, 0.158, 1)',
  gold:'albedo_color = Color(0.56, 0.386, 0.192, 1)\nmetallic = 0.34\nmetallic_specular = 0.55\nemission_enabled = true\nemission = Color(0.16, 0.095, 0.033, 1)',
  paint:'specular_mode = 2\nalbedo_texture = ExtResource("icons")\nemission_enabled = true\nemission_texture = ExtResource("icons")\nemission_energy_multiplier = 0.24\nalbedo_color = Color(1, 0.976, 0.93, 1)\ntransparency = 1\ndepth_draw_mode = 2',
  window:'albedo_color = Color(0.81, 0.83, 0.76, 1)\nemission_enabled = true\nemission = Color(0.94, 0.93, 0.88, 1)\nemission_energy_multiplier = 1.14',
  drumglazing:'albedo_color = Color(0.54, 0.59, 0.61, 1)\nemission_enabled = true\nemission = Color(0.67, 0.72, 0.77, 1)\nemission_energy_multiplier = 1.24',
  sand:'albedo_texture = ExtResource("sand_tex")\nalbedo_color = Color(0.81, 0.73, 0.67, 1)'
 };
 const ext = b.categories.map(k => `[ext_resource type="ArrayMesh" path="res://${dir}/${k}.obj" id="mesh_${k}"]`).join("\n");
 const lights = [
  ["ApseWindow", [0, 6.2, -21.7], [.92,.96,1], .62, 11.0],
  ["SanctuaryVigil", [0, 2.06, -17.9], [1,.68,.42], .60, 5.4],
  ["PillarVigil", [2.55, 3.05, 6.9], [1,.73,.47], .61, 5.2],
  ["JerusalemLamp", [7.76, 2.29, JERUSALEM_Z+.13], [1,.68,.42], .53, 3.85],
  ["NaveChandelier", [0, 8.6, -1.5], [1,.69,.42], .43, 7.6],
  ...b.votiveLights
 ];
 return `[gd_scene load_steps=${b.categories.length * 2 + b.collision.length + 23} format=3]

${ext}
[ext_resource type="Texture2D" path="res://${dir}/embroidery.webp" id="silk"]
[ext_resource type="Texture2D" path="res://${dir}/kankeli.webp" id="furnishings"]
[ext_resource type="Texture2D" path="res://${dir}/nave_limestone.webp" id="limestone"]
[ext_resource type="Texture2D" path="res://${dir}/floor_limestone.webp" id="floor_tex"]
[ext_resource type="Texture2D" path="res://${dir}/sanctuary_icons.webp" id="icons"]
[ext_resource type="Texture2D" path="res://${dir}/sanctuary_cycle.webp" id="cycle"]
[ext_resource type="Texture2D" path="res://${dir}/votive_sand.webp" id="sand_tex"]
[ext_resource type="Shader" path="res://${dir}/beeswax.gdshader" id="wax_shader"]
[ext_resource type="Shader" path="res://${dir}/beeswax_flame.gdshader" id="flame_shader"]
[ext_resource type="Shader" path="res://${dir}/baked_stone_light.gdshader" id="stone_light_shader"]
[ext_resource type="Texture2D" path="res://${dir}/indirect_lightmap.webp" id="room_lightmap"]
[ext_resource type="Script" path="res://interaction/interactable.gd" id="interactable"]
[ext_resource type="Texture2D" path="res://${dir}/period_frescoes.webp" id="period_frescoes"]
[ext_resource type="Shader" path="res://${dir}/drum_daylight.gdshader" id="daylight_shader"]
[ext_resource type="Texture2D" path="res://${dir}/psalms_and_pillar.webp" id="history"]
[ext_resource type="Texture2D" path="res://${dir}/sanctuary_christ.webp" id="christ"]
[ext_resource type="Texture2D" path="res://${dir}/sanctuary_registers.webp" id="registers"]
[ext_resource type="Texture2D" path="res://${dir}/crossing_piers.webp" id="pier_paint"]
[ext_resource type="Texture2D" path="res://${dir}/nave_saints.webp" id="saint_paint"]
[ext_resource type="ArrayMesh" path="res://${dir}/beam.obj" id="mesh_beam"]

${[
 ["stone", "limestone", "0.96, 0.935, 0.875", .92],
 ["trim", "limestone", "1, 0.976, 0.918", 1],
 ["floor", "floor_tex", "1, 1, 1", 1],
 ["embroidery", "silk", "1, 1, 1", 1.34, true],
 ["kankeli", "furnishings", "1, 1, 1", 1.26, true],
 ["conch", "christ", "1, 1, 1", .78, true],
 ["registers", "registers", "1, 1, 1", .76, true],
 ["piers", "pier_paint", "1, 1, 1", .94, true],
 ["saints", "saint_paint", "1, 1, 1", .94, true],
 ["fresco", "period_frescoes", "1, 1, 1", .94, true],
 ["history", "history", "1, 1, 1", .93, true],
 ["mural", "cycle", "1, 1, 1", .93, true]
].map(([name, texture, tint, weight, painted = false]) =>
`[sub_resource type="ShaderMaterial" id="Mat_${name}"]
shader = ExtResource("stone_light_shader")
shader_parameter/stone_albedo = ExtResource("${texture}")
shader_parameter/indirect_lightmap = ExtResource("room_lightmap")
shader_parameter/stone_tint = Color(${tint}, 1)
shader_parameter/painted = ${painted}
shader_parameter/bounce_strength = ${weight}${name === "floor" ? `
shader_parameter/receives_drum_sun = true
shader_parameter/drum_patch_a = Vector2(${numbers([drumSun[0].floor[0], drumSun[0].floor[2]])})
shader_parameter/drum_patch_b = Vector2(${numbers([drumSun[1].floor[0], drumSun[1].floor[2]])})` : ""}`).join("\n\n")}

${Object.entries(mats).map(([k, mat]) =>
 `[sub_resource type="StandardMaterial3D" id="Mat_${k}"]\nroughness = ${k === "gold" || k === "silver" ? 0.43 : 0.9}\n${mat}`).join("\n\n")}

[sub_resource type="ShaderMaterial" id="Mat_wax"]
shader = ExtResource("wax_shader")

[sub_resource type="ShaderMaterial" id="Mat_flame"]
shader = ExtResource("flame_shader")

[sub_resource type="ShaderMaterial" id="Mat_drum_sun"]
shader = ExtResource("daylight_shader")

${b.collision.map((c,i)=>`[sub_resource type="BoxShape3D" id="Shape_${i}"]\nsize = ${v(c.size)}`).join("\n\n")}

[sub_resource type="SphereShape3D" id="DoorFocus"]
radius = 0.48

[node name="SvetitskhoveliInterior" type="Node3D"]
metadata/scope = "Original Living Fresco game interior, inspired by the elongated three-nave cross-domed cathedral. Not a measured historical reconstruction."

[node name="Architecture" type="Node3D" parent="."]

${b.categories.map(k=>`[node name="${k[0].toUpperCase()+k.slice(1)}" type="MeshInstance3D" parent="Architecture"]\nmesh = ExtResource("mesh_${k}")\nmaterial_override = SubResource("Mat_${k}")\ncast_shadow = 0`).join("\n\n")}

[node name="Collision" type="StaticBody3D" parent="."]
collision_layer = 1
collision_mask = 0

${b.collision.map((c,i)=>`[node name="${c.name}" type="CollisionShape3D" parent="Collision"]\nposition = ${v(c.pos)}${c.yaw!==undefined?`\nrotation = Vector3(0, ${c.yaw.toFixed(6)}, 0)`:""}\nshape = SubResource("Shape_${i}")`).join("\n\n")}

[node name="Lighting" type="Node3D" parent="."]

[node name="DrumFill" type="DirectionalLight3D" parent="Lighting"]
transform = ${transform(drumSun[0].spot)}
light_color = Color(0.9, 0.94, 1, 1)
light_energy = 0.028
light_specular = 0.18
shadow_enabled = true
shadow_blur = 3.0
shadow_opacity = 0.94
directional_shadow_mode = 0
directional_shadow_max_distance = 10.0

${lights.map(([name,pos,c,energy,range])=>`[node name="${name}" type="OmniLight3D" parent="Lighting"]\nposition = ${v(pos)}\nlight_color = Color(${c.join(", ")}, 1)\nlight_energy = ${energy}\nomni_range = ${range}\nomni_attenuation = 0.8\nshadow_enabled = false`).join("\n\n")}

${drumSun.map(sun => `[node name="${sun.name}" type="SpotLight3D" parent="Lighting"]
transform = ${transform(sun.spot)}
light_color = Color(1, 0.926, 0.81, 1)
light_energy = 1.22
spot_range = 29.2
spot_angle = 10.5
spot_angle_attenuation = 0.8
spot_attenuation = 0.40

[node name="${sun.name}Shaft" type="MeshInstance3D" parent="Lighting"]
transform = ${transform(sun.shaft)}
mesh = ExtResource("mesh_beam")
material_override = SubResource("Mat_drum_sun")
cast_shadow = 0`).join("\n\n")}

[node name="RoomReflections" type="ReflectionProbe" parent="."]
position = Vector3(0, 5.4, -0.8)
size = Vector3(24, 13.5, 48)
max_distance = 34.0
intensity = 0.32
ambient_mode = 0
interior = true
box_projection = true

[node name="Arrival" type="Marker3D" parent="."]
position = Vector3(0, 0.08, 19.65)

[node name="Exit" type="Area3D" parent="."]
position = Vector3(0, 1.1, ${WEST_DOOR_Z - .59})
collision_layer = 4
collision_mask = 0
monitoring = false
script = ExtResource("interactable")
interaction_id = &"svetitskhoveli_exit"
prompt_text = "Leave Svetitskhoveli"

[node name="CollisionShape3D" type="CollisionShape3D" parent="Exit"]
shape = SubResource("DoorFocus")
`;
}
const dir="assets/environments/svetitskhoveli_interior", b=build();
mkdirSync(dir,{recursive:true});
for(const [p,s] of Object.entries(b.out))writeFileSync(dir+"/"+p,s);
writeFileSync(dir+"/interior.tscn",makeScene(b,dir));
writeFileSync(dir+"/interior_report.json",JSON.stringify(b.report,null,2)+"\n");
console.log(b.report);

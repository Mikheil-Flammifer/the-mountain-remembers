// Original static interior; no runtime generation. Node.js standard library only.
// Run at the project root: node tools/build_svetitskhoveli_interior.mjs
import { mkdirSync, writeFileSync } from "node:fs";
function build(){
 const PI=Math.PI, meshes={}, collision=[], categories=["stone","trim","floor","dark","gold","paint","window","flame"];
 const fmt=v=>Math.abs(v)<.000001?"0":Number(v.toFixed(5)).toString(), sub=(a,b)=>a.map((v,i)=>v-b[i]), cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]], dot=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0);
 for(const k of categories)meshes[k]={v:[],uv:[],n:[],f:[],vm:new Map(),um:new Map(),nm:new Map(),tri:0};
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
 function arch(k,cx,cz,spring,r,t,d,axis="x",n=16){
  const P=(rad,a,v)=>axis==="x"?[cx+rad*Math.cos(a),spring+rad*Math.sin(a),cz+v]:[cx+v,spring+rad*Math.sin(a),cz+rad*Math.cos(a)];
  for(let i=0;i<n;i++){const a=i*PI/n,b=(i+1)*PI/n,m=(a+b)/2;let p=P(r,a,-d/2),q=P(r,b,-d/2),s=P(r+t,a,-d/2),u=P(r+t,b,-d/2),p2=P(r,a,d/2),q2=P(r,b,d/2),s2=P(r+t,a,d/2),u2=P(r+t,b,d/2);
   face(k,[p,s,u,q],null,axis==="x"?[0,0,-1]:[-1,0,0]);face(k,[p2,q2,u2,s2],null,axis==="x"?[0,0,1]:[1,0,0]);face(k,[p,q,q2,p2],null,axis==="x"?[-Math.cos(m),-Math.sin(m),0]:[0,-Math.sin(m),-Math.cos(m)]);face(k,[s,s2,u2,u],null,axis==="x"?[Math.cos(m),Math.sin(m),0]:[0,Math.sin(m),Math.cos(m)])}
 }
 function vault(cx,z0,z1,spring,r,n=24){for(let i=0;i<n;i++){const a=i*PI/n,b=(i+1)*PI/n,P=(t,z)=>[cx+r*Math.cos(t),spring+r*Math.sin(t),z];face("stone",[P(a,z0),P(b,z0),P(b,z1),P(a,z1)],[[i*.3,z0/3],[(i+1)*.3,z0/3],[(i+1)*.3,z1/3],[i*.3,z1/3]],[-Math.cos((a+b)/2),-Math.sin((a+b)/2),0])}}
 function panel(k,cx,y,cz,w,h,axis="x",atlas=0,normal=null,arched=true){
  const P=(u,v)=>axis==="x"?[cx+u,y+v,cz]:[cx,y+v,cz+u];const uv=(u,v)=>k==="paint"?[(atlas+(u/w+.5)*.97+.015)/3,.015+.97*v/h]:[u/w+.5,v/h];
  const spring=arched?h-w/2:h;
  let a=[[-w/2,0],[w/2,0],[w/2,spring],[-w/2,spring]];
  face(k,a.map(([u,v])=>P(u,v)),a.map(([u,v])=>uv(u,v)),normal);
  if(arched)for(let i=0;i<12;i++){const t=i*PI/12,b=(i+1)*PI/12,q=[[0,spring],[w/2*Math.cos(t),spring+w/2*Math.sin(t)],[w/2*Math.cos(b),spring+w/2*Math.sin(b)]];face(k,q.map(([u,v])=>P(u,v)),q.map(([u,v])=>uv(u,v)),normal)}
 }
 // Floor, masonry, aisles, and inlaid processional path.
 box("stone",0,-.24,-.5,24.7,.48,49.4,"Floor");
 for(let x=-12;x<12;x+=1.5)for(let z=-24.5;z<24;z+=1.5){const sh=(Math.round((z+24.5)/1.5)%2)*.35,a=Math.max(-12,x+sh),b=Math.min(12,x+sh+1.47),c=Math.min(23.78,z+1.47);if(b-a>.1&&c-z>.1)face("floor",[[a,.012,z+.02],[b,.012,z+.02],[b,.012,c],[a,.012,c]],null,[0,1,0])}
 for(const x of [-2.7,2.7]){box("trim",x,.019,3,.18,.013,39);box("dark",x+(x<0?-.15:.15),.02,3,.065,.013,39)}
 for(const side of [-1,1]){
  box("stone",side*12.15,6.3,-.5,.65,12.6,49,side<0?"NorthWall":"SouthWall");
  box("trim",side*11.75,.32,-.5,.2,.64,48.5);box("trim",side*11.73,6.85,-.5,.25,.25,48.5);
  box("stone",side*6.45,11.2,14,.55,5.4,20);box("stone",side*6.45,11.2,-13,.55,5.4,10);
  box("trim",side*6.13,12.1,14,.18,.22,20);box("trim",side*6.13,12.1,-13,.18,.22,10);
  vault(side*9.2,-24,-8,7.15,2.72,16);vault(side*9.2,4,23.6,7.15,2.72,16);
  for(const z of [-18,-11,-2,7,16,21]){
   const sx=side*11.77;
   panel("paint",sx,1.7,z,3,3.95,"z",((Math.round(z)+24)%3+3)%3,[-side,0,0]);
   arch("trim",sx-side*.13,z,4.15,1.5,.16,.21,"z",10);
   for(const dz of [-1.58,1.58])box("trim",sx-side*.13,2.85,z+dz,.22,2.5,.17);
   panel("window",sx-side*.02,7.05,z,1.28,2.9,"z",0,[-side,0,0]);arch("trim",sx-side*.12,z,9.31,.64,.17,.23,"z",10);
   for(const dz of [-.75,.75])box("trim",sx-side*.12,8.18,z+dz,.23,2.25,.18);
  }
  for(const z of [-13,9,17]){panel("window",side*6.14,10.2,z,1.25,2.6,"z",0,[-side,0,0]);arch("trim",side*6.03,z,12.175,.625,.14,.2,"z",10)}
 }
 box("stone",0,8.5,24.12,24.8,17,.65,"WestWall");box("stone",0,8.5,-25.12,24.8,17,.65,"EastWall");
 panel("dark",0,.02,23.77,3.6,5.4,"x",0,[0,0,-1]);arch("trim",0,23.58,3.6,1.8,.38,.45,"x",16);
 for(const s of [-1,1]){
  box("trim",s*2,1.8,23.57,.39,3.6,.45);box("dark",s*.88,1.66,23.64,1.57,3.15,.08);
  for(const y of [.6,1.75,2.88])box("gold",s*.88,y,23.57,1.43,.09,.06);box("gold",s*.22,1.55,23.52,.09,.16,.12);
 }
 for(const x of [-6,6]){panel("paint",x,3,23.75,3.2,4.6,"x",x<0?0:2,[0,0,-1]);arch("trim",x,23.56,6,1.6,.2,.2,"x",12)}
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
  for(const [z,r] of [[9,5],[18.8,4.4],[-13,4.4]]){arch("stone",x,z,6.9,r,.55,.64,"z",16);arch("trim",x+(x<0?.4:-.4),z,6.9,r,.16,.13,"z",12)}
 }
 for(const s of [-1,1]){
  for(let i=0;i<20;i++){const a=i*PI/20,b=(i+1)*PI/20,P=(x,t)=>[x,12+6*Math.sin(t),-2+6*Math.cos(t)];face("stone",[P(s*6,a),P(s*11.83,a),P(s*11.83,b),P(s*6,b)],null,[0,-Math.sin((a+b)/2),-Math.cos((a+b)/2)])}
  box("stone",s*11.97,14.45,-2,.55,6.5,12.1);arch("trim",s*11.66,-2,12,6,.22,.2,"z",16);panel("window",s*11.65,12.45,-2,1.5,3.4,"z",0,[-s,0,0]);
  for(const z of [-8,4])box("stone",s*9.2,12.5,z,5.6,5.1,.45);
 }
 // Square-to-circle transition, drum, twelve luminous window niches, dome.
 const N=48,CZ=-2,ring=(r,y,t)=>[r*Math.cos(t),y,CZ+r*Math.sin(t)];
 for(let i=0;i<N;i++){
  const a=i*2*PI/N,b=(i+1)*2*PI/N,m=(a+b)/2,sq=t=>6/Math.max(Math.abs(Math.cos(t)),Math.abs(Math.sin(t)));
  face("stone",[ring(sq(a),17.9,a),ring(sq(b),17.9,b),ring(5.8,20,b),ring(5.8,20,a)],null,[-Math.cos(m),-.5,-Math.sin(m)]);
  face("trim",[ring(5.77,19.9,a),ring(5.77,19.9,b),ring(5.77,20.22,b),ring(5.77,20.22,a)],null,[-Math.cos(m),0,-Math.sin(m)]);
  face("stone",[ring(5.8,20.2,a),ring(5.8,20.2,b),ring(5.8,26,b),ring(5.8,26,a)],null,[-Math.cos(m),0,-Math.sin(m)]);
  face("gold",[ring(5.74,25.62,a),ring(5.74,25.62,b),ring(5.74,25.78,b),ring(5.74,25.78,a)],null,[-Math.cos(m),0,-Math.sin(m)]);
  for(let j=0;j<10;j++){const t0=j*PI/20,t1=(j+1)*PI/20,P=(t,u)=>ring(5.8*Math.cos(u),26+6.2*Math.sin(u),t),normal=[-Math.cos(m)*Math.cos(t0),-Math.sin(t1),-Math.sin(m)*Math.cos(t0)];if(j===9)face("stone",[P(a,t0),P(b,t0),[0,32.2,CZ]],null,normal);else face("stone",[P(a,t0),P(b,t0),P(b,t1),P(a,t1)],null,normal)}
 }
 for(let i=0;i<12;i++){
  const t=(i+.5)*2*PI/12,cx=5.64*Math.cos(t),cz=CZ+5.64*Math.sin(t),n=[-Math.cos(t),0,-Math.sin(t)],P=(u,y)=>[cx-Math.sin(t)*u,y,cz+Math.cos(t)*u];
  face("window",[P(-.525,21.15),P(.525,21.15),P(.525,24.25),P(-.525,24.25)],null,n);
  for(let j=0;j<12;j++){const a=j*PI/12,b=(j+1)*PI/12;face("window",[P(0,24.25),P(.525*Math.cos(a),24.25+.525*Math.sin(a)),P(.525*Math.cos(b),24.25+.525*Math.sin(b))],null,n)}
  for(const side of [-1,1])face("trim",[P(side*.64,20.95),P(side*.49,20.95),P(side*.49,24.27),P(side*.64,24.27)],null,n);
 }
 // Deep apse, conch and painted registers.
 const az=-18,ar=6,ap=(rad,y,t)=>[rad*Math.cos(t),y,az-rad*Math.sin(t)];
 for(let i=0;i<32;i++){
  const a=i*PI/32,b=(i+1)*PI/32,m=(a+b)/2;face("stone",[ap(ar,0,a),ap(ar,0,b),ap(ar,12,b),ap(ar,12,a)],null,[-Math.cos(m),0,Math.sin(m)]);
  for(let j=0;j<10;j++){const t0=j*PI/20,t1=(j+1)*PI/20,P=(t,u)=>ap(ar*Math.cos(u),12+6*Math.sin(u),t),n=[-Math.cos(m)*Math.cos(t0),-Math.sin(t1),Math.sin(m)*Math.cos(t0)];if(j===9)face("stone",[P(a,t0),P(b,t0),[0,18,az]],null,n);else face("stone",[P(a,t0),P(b,t0),P(b,t1),P(a,t1)],null,n)}
 }
 for(let i=0;i<11;i++){const t=(i+.5)*PI/11,x=5.77*Math.cos(t),z=az-5.77*Math.sin(t),n=[-Math.cos(t),0,Math.sin(t)],P=(u,y)=>[x-Math.sin(t)*u,y,z-Math.cos(t)*u],a=i%3/3,b=(i%3+1)/3;face("paint",[P(-.6,3.1),P(.6,3.1),P(.6,7),P(-.6,7)],[[a,0],[b,0],[b,1],[a,1]],n)}
 // Restrained sanctuary screen and altar. Nave and side aisles remain open.
 box("trim",0,.12,-18.1,11.5,.24,9.7);box("stone",0,.46,-14,11.6,.92,.36,"SanctuaryRail");
 for(const s of [-1,1])for(const x of [2,4.15]){const xx=s*x;box("dark",xx,1.58,-14,.1,2.28,.38);panel("paint",xx,.98,-13.76,1.7,2.42,"x",x===2?1:2,[0,0,1],false);box("gold",xx,.98,-13.74,1.75,.1,.1);box("gold",xx,3.41,-13.74,1.75,.1,.1)}
 box("dark",0,3.63,-14,11.4,.25,.5);
 for(const x of [-5.5,-3.1,-.9,.9,3.1,5.5]){box("dark",x,1.83,-14,.2,3.4,.36);box("gold",x,3.47,-14,.28,.13,.45)}
 arch("gold",0,-13.83,2.42,.9,.12,.18,"x",12);box("stone",0,.9,-19.6,2.2,1.32,1.45,"Altar");box("trim",0,1.59,-19.6,2.5,.18,1.67);
 // Unnamed burial slabs, candles and brass chandelier; no modern fixtures.
 for(const [x,z] of [[-3.9,9.3],[3.9,11.2],[-3.8,17.3],[3.8,18.1]]){box("trim",x,.032,z,1.22,.039,2.22);box("dark",x,.055,z,.055,.014,1.42);box("dark",x,.055,z-.25,.58,.014,.055)}
 for(const [x,z] of [[-4.15,16],[4.15,16],[-4.05,1.3],[4.05,1.3],[-3.2,-11],[3.2,-11]]){
  cylinder("dark",x,.15,z,.52,.43,.3,10);cylinder("gold",x,.68,z,.085,.085,.87,8);cylinder("gold",x,1.17,z,.64,.64,.12,12);
  for(let i=0;i<7;i++){const t=i*2*PI/7,xx=x+.43*Math.cos(t),zz=z+.43*Math.sin(t),h=.2+(i%3)*.07;cylinder("trim",xx,1.25+h/2,zz,.035,.033,h,5);cylinder("flame",xx,1.25+h+.07,zz,.048,.004,.14,5)}
  collision.push({name:"CandleStand_"+collision.length,pos:[x,.64,z],size:[.85,1.28,.85]})
 }
 for(let i=0;i<24;i++){const a=i*2*PI/24,b=(i+1)*2*PI/24,P=(r,y,t)=>[r*Math.cos(t),y,CZ+r*Math.sin(t)];face("gold",[P(2.82,7.76,a),P(2.82,7.76,b),P(2.82,7.96,b),P(2.82,7.96,a)],null,[Math.cos(a),0,Math.sin(a)]);face("gold",[P(2.48,7.94,a),P(2.82,7.94,a),P(2.82,7.94,b),P(2.48,7.94,b)],null,[0,1,0]);if(i%2===0){const x=2.65*Math.cos(a),z=CZ+2.65*Math.sin(a);cylinder("trim",x,8.12,z,.045,.042,.35,5);cylinder("flame",x,8.37,z,.055,.003,.14,5)}}
 for(const [x,z] of [[-2.65,CZ],[2.65,CZ],[0,CZ-2.65],[0,CZ+2.65]])cylinder("dark",x,13.5,z,.035,.035,11,6);
 for(const [z,y] of [[23.55,8.7],[-23.6,8.9]]){box("gold",0,y,z,.23,2.3,.13);box("gold",0,y+.35,z,1.42,.23,.13)}
 for(let i=0;i<12;i++){const a=(i+.5)*PI/12;collision.push({name:"Apse_"+i,pos:[ar*Math.cos(a),4,az-ar*Math.sin(a)],size:[.48,8,1.60],yaw:a})}
 const out={},report={scope:"Original stylized interior, not a measured reconstruction",triangles:{},collision_shapes:collision.length};
 for(const k of categories){const m=meshes[k];out[k+".obj"]=["# The Mountain Remembers, original interior: "+k,...m.v.map(s=>"v "+s),...m.uv.map(s=>"vt "+s),...m.n.map(s=>"vn "+s),"s off",...m.f].join("\n")+"\n";report.triangles[k]=m.tri}
 report.total_triangles=Object.values(report.triangles).reduce((a,b)=>a+b,0);return {out,collision,report,categories}
}
function makeScene(b,dir){
 const v=a=>`Vector3(${a.map(x=>Number(x.toFixed(5))).join(", ")})`, mats={
 stone:'albedo_color = Color(0.89, 0.79, 0.65, 1)\nalbedo_texture = ExtResource("9_stone_tex")',
 trim:'albedo_color = Color(1, 0.91, 0.73, 1)\nalbedo_texture = ExtResource("9_stone_tex")',
 floor:'albedo_color = Color(0.68, 0.64, 0.54, 1)\nalbedo_texture = ExtResource("9_stone_tex")',
 dark:'albedo_color = Color(0.24, 0.17, 0.12, 1)',gold:'albedo_color = Color(0.63, 0.45, 0.24, 1)\nmetallic = 0.18',
 paint:'albedo_texture = ExtResource("10_fresco")\nalbedo_color = Color(1, 0.93, 0.82, 1)',
 window:'albedo_color = Color(0.83, 0.77, 0.57, 1)\nemission_enabled = true\nemission = Color(1, 0.86, 0.59, 1)\nemission_energy_multiplier = 0.72',
 flame:'albedo_color = Color(1, 0.68, 0.25, 1)\nemission_enabled = true\nemission = Color(1, 0.65, 0.22, 1)\nemission_energy_multiplier = 1.5'};
 const ext=b.categories.map((k,i)=>`[ext_resource type="ArrayMesh" path="res://${dir}/${k}.obj" id="${i+1}_${k}"]`).join("\n");
 const lights=[["WestNave",[0,7,16],[1,.81,.58],1.05,15],["Nave",[0,9,6],[1,.85,.65],1.2,18],["DomeDaylight",[0,22,-2],[.9,.89,.79],1.8,24],["Crossing",[0,8,-2],[1,.82,.59],1.05,17],["Sanctuary",[0,7,-16],[1,.76,.48],1.25,16],["NorthAisle",[-9,5,4],[1,.79,.57],.72,18],["SouthAisle",[9,5,4],[1,.79,.57],.72,18]];
 return `[gd_scene load_steps=${1+11+8+b.collision.length+1} format=3]

${ext}
[ext_resource type="Texture2D" path="res://assets/environments/svetitskhoveli_full/fortress_stone.webp" id="9_stone_tex"]
[ext_resource type="Texture2D" path="res://${dir}/fresco_panels.svg" id="10_fresco"]
[ext_resource type="Script" path="res://interaction/interactable.gd" id="11_interactable"]

${b.categories.map(k=>`[sub_resource type="StandardMaterial3D" id="Mat_${k}"]\ncull_mode = 2\nroughness = 0.9\n${mats[k]}`).join("\n\n")}

${b.collision.map((c,i)=>`[sub_resource type="BoxShape3D" id="Shape_${i}"]\nsize = ${v(c.size)}`).join("\n\n")}

[sub_resource type="SphereShape3D" id="DoorFocus"]
radius = 0.48

[node name="SvetitskhoveliInterior" type="Node3D"]
metadata/scope = "Original Living Fresco game interior, inspired by the elongated three-nave cross-domed cathedral. Not a measured historical reconstruction."

[node name="Architecture" type="Node3D" parent="."]

${b.categories.map((k,i)=>`[node name="${k[0].toUpperCase()+k.slice(1)}" type="MeshInstance3D" parent="Architecture"]\nmesh = ExtResource("${i+1}_${k}")\nmaterial_override = SubResource("Mat_${k}")\ncast_shadow = 0`).join("\n\n")}

[node name="Collision" type="StaticBody3D" parent="."]
collision_layer = 1
collision_mask = 0

${b.collision.map((c,i)=>`[node name="${c.name}" type="CollisionShape3D" parent="Collision"]\nposition = ${v(c.pos)}${c.yaw!==undefined?`\nrotation = Vector3(0, ${c.yaw.toFixed(6)}, 0)`:""}\nshape = SubResource("Shape_${i}")`).join("\n\n")}

[node name="Lighting" type="Node3D" parent="."]

${lights.map(([name,pos,c,energy,range])=>`[node name="${name}" type="OmniLight3D" parent="Lighting"]\nposition = ${v(pos)}\nlight_color = Color(${c.join(", ")}, 1)\nlight_energy = ${energy}\nomni_range = ${range}\nomni_attenuation = 0.8\nshadow_enabled = false`).join("\n\n")}

[node name="Arrival" type="Marker3D" parent="."]
position = Vector3(0, 0.08, 18.4)

[node name="Exit" type="Area3D" parent="."]
position = Vector3(0, 1.1, 22.45)
collision_layer = 4
collision_mask = 0
monitoring = false
script = ExtResource("11_interactable")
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

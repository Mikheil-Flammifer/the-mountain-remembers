// An interpretation of the movable furnishings, separate from the masonry
// and fresco programmes. All coordinates are metres in the cathedral's frame.
const quad = [[0,0], [1,0], [1,1], [0,1]];
const silk = {
 lamentation: [5,4,1249,570], dormition: [5,582,620,1249], curtain: [633,584,1249,1248],
};
const panels = {
 virgin: [4,4,414,598], christ: [422,4,832,598], crucifixion: [840,4,1250,598],
 pillar: [4,608,414,1248], nino: [425,608,620,1248], mirian: [634,608,830,1248],
 cloth: [841,608,1249,1248], vine: [848,613,1242,698], blessing: [506,14,745,267],
 velvet: [945,1064,975,1090],
};

export function furnishChurch(ctx) {
 const {face, box, profile, cylinder, flame, candle, collision} = ctx;
 const surface = (name, point, normal, corners = quad) => {
  const [left,top,right,bottom] = silk[name] ?? panels[name];
  face(silk[name] ? "embroidery" : "kankeli", corners.map(([u,v]) => point(u,v)),
   corners.map(([u,v]) => [(left+(right-left)*u)/1254, 1-(bottom+(top-bottom)*v)/1254]), normal);
 };
 const panel = (name,x,y,z,w,h) =>
  surface(name, (u,v) => [x+w*(u-.5),y+h*v,z], [0,0,1]);
 const proxy = (name,pos,size) => collision.push({name,pos,size});

 // The original low royal doors close in front of the curtain. The two
 // halves hang from a single rail with wider pleats near the gathered hem.
 box("gold",0,1.795,-14.18,1.93,.034,.037);
 for (const side of [-1,1]) {
  const drape = (u,v) => {
   const spread = side<0 ? 1-u : u;
   const gap = .105 + .37*(1-v);
   const ripple = Math.sin(spread*9*Math.PI);
   return [side*(gap+(.92-gap)*spread), .24+1.55*v+.018*ripple*(1-v), -14.205+.054*ripple];
  };
  for (let i=0; i<32; i++) {
   const corners = quad.map(([u,v]) => [(i+u)/32,v]);
   surface("curtain",drape,[0,0,1],corners);
  }

  // Panel icons set into the inner bays. Leave the outer bays open.
  const x = side*2.13;
  box("wood",x,1.314,-13.99,.716,.984,.104);
  for (const sign of [-1,1]) {
   box("gold",x+sign*.335,1.313,-13.927,.029,.973,.036);
   box("gold",x,1.313+sign*.471,-13.927,.69,.031,.036);
  }
  panel(side<0 ? "virgin" : "christ",x,.854,-13.935,.644,.918);
  panel("curtain",x,.215,-13.762,.443,.526);
  panel("vine",x,.215,-13.761,.443,.083);
  box("gold",x,.746,-13.764,.48,.017,.016);
  // Narrow tapers on the ledge. A suspended oil lamp hangs off the beam.
  for (let i=0; i<3; i++) {
   const cx = x+side*(.465+i*.099);
   profile("gold",cx,-13.90,[[.042,.82],[.026,.84],[.019,.89],[.028,.90]],8);
   candle(cx,.89,-13.90,[.21,.295,.17][i],.009,true,.004,i+side*4);
  }
  const lampX=side*1.44;
  box("wood",lampX,1.876,-13.672,.053,.063,.51);
  lamp(lampX,1.245,-13.45,1.85);
 }

 function lamp(x,y,z,top) {
  profile("gold",x,z,[[.018,y-.079],[.05,y-.049],[.088,y+.015],[.095,y+.038],
   [.081,y+.055],[.066,y+.05],[.059,y+.017]],12);
  cylinder("dark",x,y+.025,z,.06,.06,.012,10);
  for (let i=0; i<3; i++) {
   const a = i*Math.PI*2/3;
   const end = [x+.085*Math.cos(a), y+.036, z+.085*Math.sin(a)];
   face("silver",quad.map(([u,v])=>[x+(end[0]-x)*(1-v)+.005*(u-.5),
    end[1]+(top-end[1])*v,z+(end[2]-z)*(1-v)]),null,[0,0,1]);
  }
  flame(x,y+.032,z,.064,.004,3*x);
 }

 // A silver-faced wooden pre-altar cross, offset from the royal doors.
 const cx=-4.42, cz=-12.72;
 proxy("PreAltarCross",[cx,1.47,cz],[.76,2.94,.66]);
 box("trim",cx,.095,cz,.87,.16,.76);
 box("trim",cx,.233,cz,.71,.12,.60);
 box("wood",cx,.463,cz,.48,.34,.43);
 for (const h of [.319,.607]) box("gold",cx,h,cz,.527,.044,.48);
 const arm = 2.39;
 for (const [dx,y,w,h] of [[0,1.899,.184,2.56],[-.425,arm,.67,.19],[.425,arm,.67,.19],
  [0,3.133,.299,.16],[-.731,arm,.14,.305],[.731,arm,.14,.305]]) {
  const cap = w===.14 || w===.299;
  box("wood",cx+dx,y,cz,w,h,cap ? .169 : .145);
  box("silver",cx+dx,y,cz+(cap ? .095 : .078),w-.018,h-.012,.012);
 }
 for (const [dx,h] of [[0,3.13],[0,2.81],[0,2.006],[0,1.65],[0,1.29],[0,.93],
  [-.73,arm],[.73,arm],[-.4,arm],[.4,arm]]) {
  // A chased four-lobed boss surrounding each small cross.
  const edge = (i,r) => {
   const a = Math.PI*i/8, d=r*(1+.18*Math.cos(4*a));
   return [cx+dx+d*Math.cos(a),h+d*Math.sin(a),cz+.108];
  };
  for (let i=0;i<16;i++) face("gold",[edge(i,.054),edge(i,.064),edge(i+1,.064),edge(i+1,.054)],null,[0,0,1]);
  box("gold",cx+dx,h,cz+.108,.119,.025,.014);
  box("gold",cx+dx,h,cz+.108,.025,.117,.014);
 }
 for (const s of [-1,1]) {
  box("gold",cx+s*.073,1.902,cz+.087,.008,2.49,.009);
  box("gold",cx,arm+s*.08,cz+.087,1.47,.009,.01);
 }
 for (let i=0;i<3;i++) panel("vine",cx,.326+i*.092,cz+.219,.463,.088);
 box("gold",cx,arm,cz+.095,.288,.299,.016);
 panel("blessing",cx,arm-.133,cz+.105,.25,.267);

 // An embroidered cloth drapes over the slab and down its sides, leaving
 // the existing Gospel, vigil lamps and standing cross on the tabletop.
 function coveredTable(x,z,y,w,d,bottom,frontCloth) {
  const left = x-w/2, front = z+d/2;
  surface("velvet",(u,v)=>[left+w*u,y,front-d*v],[0,1,0]);
  for (const s of [-1,1]) {
   surface("curtain",(u,v)=>[x+s*w/2,bottom+(y-bottom)*v,z-s*(u-.5)*d],[s,0,0]);
   surface(s>0 ? frontCloth : "curtain",(u,v)=>[x+s*(u-.5)*w,bottom+(y-bottom)*v,z+s*d/2],[0,0,s]);
   box("gold",x,bottom+.012,z+s*(d/2+.004),w,.018,.014);
  }
 }
 coveredTable(0,-19.6,1.687,2.52,1.696,.255,"lamentation");
 // Silver corner plates on the closed Gospel and an icon at the crossing.
 for (const s of [-1,1]) for (const t of [-1,1])
  box("silver",s*.295,1.807,-19.4+t*.231,.101,.015,.078);
 box("gold",0,2.48,-19.955,.166,.18,.023);
 panel("blessing",0,2.401,-19.941,.143,.156);
 // Prothesis table in the north of the sanctuary.
 const prepX=-3.67, prepZ=-18.25;
 box("stone",prepX,.66,prepZ,1.34,.92,.79,"Prothesis");
 coveredTable(prepX,prepZ,1.131,1.37,.82,.27,"curtain");
 function chalice(x,y,z) {
  profile("silver",x,z,[[.097,y],[.097,y+.016],[.036,y+.045],[.021,y+.084],
   [.041,y+.104],[.022,y+.131],[.028,y+.16],[.08,y+.204],[.089,y+.298],
   [.079,y+.299],[.071,y+.215],[.004,y+.17]],12);
  profile("gold",x,z,[[.089,y+.275],[.091,y+.292]],12);
 }
 chalice(prepX-.33,1.134,prepZ);
 profile("silver",prepX+.19,prepZ,[[.096,1.134],[.038,1.16],[.033,1.20],
  [.167,1.218],[.187,1.25],[.166,1.23],[.002,1.218]],16);
 // The cloth extends a little beyond the rim of the paten.
 surface("dormition",(u,v)=>[prepX+.19+.395*(u-.5),1.255,prepZ+.401*(.5-v)],[0,1,0]);
 // A covered censer with three chains gathered over a hook.
 const incenseX=prepX+.51;
 profile("silver",incenseX,prepZ,[[.066,1.133],[.042,1.16],[.086,1.214],[.087,1.242],
  [.068,1.268],[.057,1.31],[.012,1.37]],10);
 cylinder("gold",incenseX,1.37,prepZ,.018,.017,.061,6);
 for (const dx of [-.078,0,.078])
  face("gold",quad.map(([u,v])=>[incenseX+dx*(1-v)+.005*(u-.5),1.24+.414*v,prepZ+(dx===0 ? .091 : 0)*(1-v)]),null,[0,0,1]);
 box("wood",incenseX,1.404,prepZ-.182,.027,.55,.025);
 box("gold",incenseX,1.664,prepZ-.094,.027,.024,.217);

 // A freestanding sloped book desk. The gutter and raised outer leaves
 // make the opening legible without inventing a Georgian manuscript text.
 const lx=3.18, lz=-12.48;
 proxy("ReadingDesk",[lx,.71,lz],[.83,1.42,.64]);
 box("wood",lx,.112,lz,.69,.191,.56);
 profile("wood",lx,lz,[[.247,.198],[.168,.31],[.105,.365],[.086,.91],[.157,.99],[.265,1.1]],8);
 for (const h of [.345,.975]) cylinder("gold",lx,h,lz,.144,.144,.024,8);
 const desk = (u,v,dy=0) => [lx+.86*(u-.5),.998+.278*v+dy,lz+.325-.65*v];
 face("wood",quad.map(([u,v])=>desk(u,v)),null,[0,1,0]);
 face("wood",quad.map(([u,v])=>desk(u,v,-.062)),null,[0,-1,0]);
 for (const s of [-1,1]) {
  face("wood",quad.map(([u,v])=>[lx+s*.43,.998+.278*u-.062*v,lz+.325-.65*u]),null,[s,0,0]);
  face("wood",quad.map(([u,v])=>[lx+.86*(u-.5),1.137-.139*s-.062*v,lz+s*.325]),null,[0,0,s]);
 }
 box("gold",lx,1.013,lz+.312,.866,.047,.037);
 for (const side of [-1,1]) {
  const leaf = (u,v,dy) => [lx+side*(.005+.325*u),1.059+.194*v+.024*Math.sin(u*2.8)+dy,lz+.224-.453*v];
  for (const v of [0,1]) for (let i=0;i<5;i++)
   face("silver",quad.map(([u,t])=>leaf((i+u)/5,v,-.018*t)),null,[0,0,1-2*v]);
  face("silver",quad.map(([u,v])=>leaf(1,v,-.018*u)),null,[side,0,0]);
  for (let i=0;i<5;i++) face("silver",quad.map(([u,v])=>leaf((i+u)/5,v,0)),null,[0,1,0]);
  for (const v0 of [.091,.90]) face("gold",quad.map(([u,v])=>leaf(.11+.78*u,v0+v*.014,.003)),null,[0,1,0]);
  for (let i=0;i<10;i++) {
   const length = i===9 ? .48 : .67;
   face("wood",quad.map(([u,v])=>leaf(.154+length*u,.77-i*.062+.008*v,.003)),null,[0,1,0]);
  }
 }
 panel("cloth",lx,.54,lz+.324,.404,.461);
 // The Crucifixion hangs on the north stand. Its older cross and textile
 // are retained behind the panel, inside the raised gilt border.
 panel("crucifixion",-8.10,.868,-8.008,.699,.902);

 // A small hinged icon at the foot of the Pillar. The wings fold in towards
 // the viewer. Its full-size centre panel measures 17 by 36 cm.
 const tx=4.65,tz=10.31;
 proxy("PillarIconDesk",[tx,.66,tz],[.62,1.32,.48]);
 box("wood",tx,.51,tz,.384,.985,.33);
 box("wood",tx,.977,tz,.625,.087,.48);
 box("gold",tx,1.017,tz,.62,.014,.473);
 panel("curtain",tx,.234,tz+.17,.365,.691);
 box("silver",tx,1.204,tz,.18,.36,.033);
 panel("pillar",tx,1.028,tz+.018,.17,.351);
 for (const side of [-1,1]) {
  const wing = (u,v) => [tx+side*(.091+.079*u),1.026+.356*v,tz+.017+.044*u];
  surface(side<0 ? "nino" : "mirian",(u,v)=>wing(side<0 ? 1-u : u,v),[0,0,1]);
  face("silver",quad.map(([u,v])=>wing(u,v)),null,[0,0,-1]);
  cylinder("gold",tx+side*.09,1.202,tz+.017,.006,.006,.36,6);
  profile("gold",tx+side*.237,tz+.102,[[.039,1.025],[.017,1.08],[.031,1.118]],8);
  candle(tx+side*.237,1.111,tz+.102,.166,.009,true,.005,side*3);
 }

 // Small votive sockets at the head of a memorial slab, clear of its carving.
 for (let i=0; i<3; i++) {
  const x=-3.34+(i-1)*.117;
  profile("gold",x,-11.191,[[.047,.063],[.034,.077],[.014,.09],[.021,.12]],8);
  candle(x,.11,-11.191,[.16,.228,.117][i],.009,true,-.003,i*1.77);
 }

 // A reserved seat by the north-east pier looks across the nave. The plain
 // wall bench and the seat leave the central processional route open.
 const sx=-4.07, sz=-8;
 proxy("RoyalSeat",[sx,1.314,sz],[1.36,2.628,1.41]);
 box("wood",sx,.111,sz,1.48,.18,1.48);
 box("wood",sx,.388,sz,.99,.39,1.03);
 box("gold",sx,.585,sz,1.02,.036,1.059);
 box("wood",sx-.505,1.415,sz,.12,1.78,1.15);
 surface("cloth",(u,v)=>[sx-.441,.609+1.62*v,sz+(.5-u)*1.03],[1,0,0]);
 surface("velvet",(u,v)=>[sx+.501-.939*v,.605,sz+(.5-u)*.995],[0,1,0]);
 for (const s of [-1,1]) {
  for (const t of [-1,1]) {
   const x=sx+s*.535,z=sz+t*.563;
   profile("wood",x,z,[[.086,.198],[.086,.68],[.047,.84],[.055,.942],[.038,2.15],[.081,2.279]],8);
   cylinder("gold",x,2.205,z,.075,.087,.067,8);
   cylinder("gold",x,.944,z,.071,.071,.052,8);
  }
  box("wood",sx,.936,sz+s*.56,1.073,.102,.101);
 }
 box("wood",sx,2.338,sz,1.34,.14,1.39);
 box("gold",sx,2.427,sz,1.379,.047,1.428);
 for (const s of [-1,1]) {
  const roof = (u,v) => [sx+.679*s*(1-v),2.45+.245*v,sz+.708*(2*u-1)*(1-v)];
  const tri = [roof(0,0),roof(1,0),roof(.5,1)];
  face("wood",tri,null,[0,1,0]);
  face("wood",tri.map(([x,y,z])=>[sx+(z-sz)*.679/.708,y,sz+(x-sx)*.708/.679]),null,[0,1,0]);
  surface("vine",(u,v)=>[sx+s*.671,2.272+.124*v,sz+s*(.5-u)*1.353],[s,0,0]);
  surface("vine",(u,v)=>[sx+s*(u-.5)*1.326,2.272+.124*v,sz+s*.696],[0,0,s]);
 }
 box("wood",-11.41,.464,12.16,.52,.112,2.49);
 proxy("WallBench",[-11.41,.27,12.16],[.52,.5,2.49]);
 for (const z of [11.19,13.13]) box("wood",-11.41,.22,z,.42,.399,.114);
}

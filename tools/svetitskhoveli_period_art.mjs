// The 4 × 4 atlas retains distinct paintings from the first interior pass
// and adds the documented north-wall scenes. Only decoration is tiled.
export const Fresco = Object.freeze({
 mariam: 0, alexander: 1, zodiac: 2, psalmsEnding: 3,
 canopy: 4, prophets: 5, ornament: 6, annunciation: 7,
 council: 8, abraham: 9, trinity: 10, teachers: 11,
 healing: 12, constantine: 13, blessing: 14, dome: 15,
});

export function frescoUV(slot, u, v) {
 const inset = .014;
 return [
  (slot % 4 + inset + (1 - 2 * inset) * u) / 4,
  1 - (Math.floor(slot / 4) + 1 - inset - (1 - 2 * inset) * v) / 4,
 ];
}

// The ornament cell contains only nonfigurative pigment and patterns.
const ornamentBands = {vine: [.025, .294], stars: [.355, .626], plaster: [.690, .971]};
export function ornamentUV(motif, u, v) {
 const [low, high] = ornamentBands[motif];
 return frescoUV(Fresco.ornament, u, low + (high - low) * v);
}

const QUAD = [[0, 0], [1, 0], [1, 1], [0, 1]];
const TAU = Math.PI * 2;

export function periodDecor({face, box, arch, cylinder, profile, candle, flame, panel, collision, recordFresco}) {
 const painting = (texture, point, normal) =>
  face("fresco", QUAD.map(([u, v]) => point(u, v)), QUAD.map(([u, v]) => texture(u, v)), normal);
 const wallPanel = (texture, x, z, width, bottom, height, nx, nz) =>
  painting(texture, (u, v) => [x + nz * width * (u - .5), bottom + v * height,
   z - nx * width * (u - .5)], [nx, 0, nz]);
 const trim = (motif, ...surface) => wallPanel((u, v) => ornamentUV(motif, u, v), ...surface);
 const figure = (subject, location, ...surface) => {
  const slot = recordFresco(subject, location);
  wallPanel((u, v) => frescoUV(slot, u, v), ...surface);
 };

 // Ground-level north bays show distinct subjects belonging to the documented
 // group near the large arch. The south Psalms program occupies only one bay.
 const lowerWalls = [
  [-1, [
   [-23.6, -17.7], [-17.7, -11.8], [-11.8, -5.9], [-5.9, 0],
   [5.9, 9.8, "constantine"], [9.8, 13.9, "teachers"], [13.9, 18.5, "trinity"],
   [18.5, 23.6, "healing"],
  ]],
  [1, [
   [-23.6, -18.34, "psalmsEnding"], [-18.34, -12.63, "zodiac"], [-12.63, -7.35],
   [-4.72, .90], [.90, 6.53], [6.53, 12.17], [12.17, 17.79], [17.79, 23.6],
  ]],
 ];
 for (const [side, bays] of lowerWalls) for (const [left, right, subject] of bays) {
  const center = (left + right) / 2, width = right - left;
  const x = side * 11.786, normal = -side;
  trim("vine", x, center, width - .043, .70, .83, normal, 0);
  trim("vine", x, center, width - .043, 6.29, .65, normal, 0);
  if (subject) {
   const height = side < 0 ? 3.67 : 4.76;
   figure(subject, side < 0 ? "North wall, west arm" : "South wall by the sanctuary",
    x, center, width - .055, 1.53, height, normal, 0);
   if (side < 0) trim("stars", x, center, width - .055, 5.20, 1.09, normal, 0);
  } else {
   trim("plaster", x, center, width - .055, 1.53, 3.84, normal, 0);
   trim("stars", x, center, width - .055, 5.37, .92, normal, 0);
  }
 }

 // Keep the north-arch group together in a bay where the paintings can
 // be seen from the floor. The upper register sits below the aisle vault.
 const northWall = -11.786, archBay = 2.95;
 trim("vine", northWall, archBay, 5.86, .70, .83, 1, 0);
 trim("vine", northWall, archBay, 5.86, 6.29, .65, 1, 0);
 figure("council", "North arch group, central register", northWall, archBay, 3.70, 1.53, 2.54, 1, 0);
 trim("plaster", northWall, .55, 1.06, 1.53, 2.54, 1, 0);
 trim("plaster", northWall, 5.35, 1.06, 1.53, 2.54, 1, 0);
 figure("abraham", "North arch group, above the Council", northWall, 1.48, 2.87, 4.11, 2.18, 1, 0);
 figure("annunciation", "North arch group, upper register", northWall, 4.42, 2.87, 4.11, 2.18, 1, 0);

 // Nonfigurative paint continues along the window bays of the upper nave.
 const clerestory = [[4.20, 8.31], [9.68, 13.45], [13.50, 16.32], [17.68, 21.46],
  [21.52, 23.60], [-17.78, -13.70], [-12.30, -8.43]];
 for (const side of [-1, 1]) {
  for (const [left, right] of clerestory) {
   const width = right - left, center = (left + right) / 2;
   trim("plaster", side * 6.146, center, width, 10.01, 2.85, -side, 0);
   trim("stars", side * 6.146, center, width, 12.86, .89, -side, 0);
   trim("vine", side * 6.144, center, width, 9.27, .74, -side, 0);
  }
  trim("plaster", side * 3.89, 23.76, 3.44, .75, 5.15, 0, -1);
  trim("vine", side * 3.89, 23.755, 3.44, 5.9, .83, 0, -1);
  trim("plaster", side * 8.65, 23.76, 5.66, 1.15, 5.85, 0, -1);
  trim("plaster", side * 9.15, -24.77, 4.68, 1.05, 5.62, 0, 1);
 }
 trim("stars", 0, 23.74, 5.3, 9.98, 5.6, 0, -1);

 // Mariam is on the east face and Alexander on the north face of the
 // southwestern pier. The unnamed young ruler belongs to the opposite pier.
 figure("mariam", "Southwest pier, east face", 6, 3.157, 1.55, 1.23, 3.28, 0, -1);
 figure("alexander", "Southwest pier, north face", 5.157, 4, 1.55, 1.23, 3.28, -1, 0);
 figure("blessing", "Northwest crossing pier", -6, 4.843, 1.42, 1.23, 3.28, 0, 1);
 for (const x of [-6, 6]) for (const z of [-8, 4, 14]) {
  if (x !== -6 || z !== 4) trim("plaster", x, z + .843, 1.38, 1.49, 2.78, 0, 1);
  trim("vine", x, z + .845, 1.42, 4.51, .48, 0, 1);
  trim("stars", x, z + .843, 1.38, 4.99, 1.23, 0, 1);
 }

 // One canopy Pantocrator. Distribute the three different figures from the
 // former triptych over three uprights, using each crop only once.
 const canopy = recordFresco("canopy", "Ceiling of the Life-Giving Pillar");
 painting((u, v) => frescoUV(canopy, u, v),
  (u, v) => [4.65 + (u - .5) * 2.72, 5.443, 8.4 + (v - .5) * 2.72], [0, -1, 0]);
 const prophets = recordFresco("prophets", "Three distinct figures on the Pillar canopy");
 const figures = [[0, 1, -1.19], [-1, 0, -1.19], [0, -1, 1.19]];
 for (const [index, [nx, nz, offset]] of figures.entries()) {
  const start = [0.011, .337, .662][index], end = [.325, .65, .990][index];
  wallPanel((u, v) => frescoUV(prophets, start + (end - start) * u, .02 + .96 * v),
   4.65 + nx * 1.369 + nz * offset, 8.4 + nz * 1.369 - nx * offset, .31, 3.04, 1.21, nx, nz);
 }

 for (const side of [-1, 1]) {
  const suffix = side < 0 ? "North" : "South";
  box("trim", side * 9.93, 5.50, 16.49, 3.74, .34, 13.86, suffix + "GalleryDeck");
  box("dark", side * 9.82, 5.30, 16.49, 3.59, .10, 13.75);
  box("trim", side * 8.10, 5.64, 16.49, .30, .44, 13.93);
  box("dark", side * 7.99, 6.39, 16.49, .19, .14, 13.83);
  box("trim", side * 7.98, 5.76, 16.49, .18, .16, 13.80);
  for (let post = 0; post <= 30; post++) {
   const z = 9.65 + post * .455;
   const radius = post % 5 === 0 ? .091 : .052;
   cylinder("dark", side * 8.0, 6.08, z, radius * 1.18, radius, .62, 6);
   if (post % 5 === 0) box("gold", side * 7.989, 6.24, z, .16, .046, .162);
  }
  for (const z of [10.05, 14.25, 18.85, 23.03]) {
   cylinder("trim", side * 8.25, 2.69, z, .19, .19, 4.87, 8);
   box("trim", side * 8.25, .16, z, .51, .32, .54);
   collision.push({name: suffix + "GalleryColumn" + Math.round(z), pos: [side * 8.25, 2.6, z],
    size: [.41, 5.2, .43]});
   box("trim", side * 8.25, 5.15, z, .61, .35, .55);
  }
  for (const [z, radius] of [[12.15, 2.10], [16.55, 2.3], [20.94, 2.09]]) {
   arch("trim", side * 8.24, z, 3.19, radius, .17, .29, "z", 12);
   trim("vine", side * 7.942, z, radius * 1.95, 5.40, .20, -side, 0);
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

 // A stone aedicule in the south aisle recalls the Holy Sepulchre chapel.
 // Build its recessed west-facing opening from jambs, lintel and depth.
 const chapelX = 9.45, chapelZ = .26;
 box("trim", chapelX, .10, chapelZ, 3.15, .20, 3.06, "JerusalemChapelBase");
 box("stone", chapelX + .64, 1.55, chapelZ, 1.38, 2.9, 2.71, "JerusalemChapel");
 for (const side of [-1, 1]) {
  box("stone", chapelX - .66, 1.41, chapelZ + side * 1.01, 1.24, 2.55, .70, "ChapelJamb" + side);
  cylinder("trim", chapelX - 1.22, 1.39, chapelZ + side * .91, .145, .103, 2.40, 8);
  box("trim", chapelX - 1.21, 2.53, chapelZ + side * .91, .34, .16, .32);
 }
 arch("trim", chapelX - 1.17, chapelZ, 1.99, .67, .18, .27, "z", 14);
 panel("dark", chapelX - .014, .18, chapelZ, 1.26, 2.45, "z", [-1, 0, 0]);
 box("trim", chapelX, 2.86, chapelZ, 2.91, .30, 2.91);
 trim("vine", chapelX - 1.47, chapelZ, 2.75, 2.737, .20, -1, 0);
 profile("trim", chapelX, chapelZ, [[1.16, 3.0], [1.12, 3.23], [.85, 3.53], [.55, 3.77],
  [.20, 3.95], [.16, 4.03]], 12);
 box("gold", chapelX, 4.20, chapelZ, .09, .46, .09);
 box("gold", chapelX, 4.26, chapelZ, .08, .08, .33);
 profile("gold", chapelX - .81, chapelZ, [[.03, 1.64], [.14, 1.68], [.165, 1.74], [.147, 1.76]], 12);
 cylinder("dark", chapelX - .81, 2.22, chapelZ, .013, .013, .94, 6);
 flame(chapelX - .81, 1.74, chapelZ, .087, .003, .29);

 // Narrow carved stands with gilded crosses at the heads of the aisles.
 for (const [x, z, motif, name] of [[-8.10, -8.14, "vine", "NorthIconStand"],
  [9.35, 2.78, "stars", "SouthIconStand"]]) {
  box("trim", x, .20, z, .79, .40, .52, name);
  box("dark", x, .62, z - .08, .14, .53, .16);
  box("dark", x, 1.33, z, .83, 1.17, .18);
  trim(motif, x, z + .095, .64, .87, .87, 0, 1);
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
 for (const x of [-1.44, 1.44]) {
  profile("gold", x, -19.03, [[.07, 1.68], [.10, 1.70], [.073, 1.76], [.056, 1.86]], 8);
  flame(x, 1.84, -19.03, .087, .007, x);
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
   wall(a, b, spring + .59, 26);
  }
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

// Paintings and furnishings for the late-17th-century interior.
// Tile positions match period_frescoes.webp, read left to right from the top.
export const Fresco = Object.freeze({
 mariam: 0, alexander: 1, mirian: 2, zodiac: 3, apocalypse: 4, pillar: 5,
 canopy: 6, prophets: 7, border: 8,
});

export function frescoUV(slot, u, v) {
 const inset = .014;
 return [
  (slot % 3 + inset + (1 - 2 * inset) * u) / 3,
  1 - (Math.floor(slot / 3) + 1 - inset - (1 - 2 * inset) * v) / 3,
 ];
}

const QUAD = [[0, 0], [1, 0], [1, 1], [0, 1]];
const TAU = Math.PI * 2;

export function periodDecor({face, box, arch, cylinder, profile, candle, flame, panel, collision}) {
 const painting = (slot, point, normal, bottom = 0, top = 1) =>
  face("fresco", QUAD.map(([u, v]) => point(u, v)),
   QUAD.map(([u, v]) => frescoUV(slot, u, bottom + (top - bottom) * v)), normal);
 const wallPanel = (slot, x, z, width, bottom, height, nx, nz, low = 0, high = 1) =>
  painting(slot, (u, v) => [x + nz * width * (u - .5), bottom + v * height,
   z - nx * width * (u - .5)], [nx, 0, nz], low, high);

 // Continuous painted plaster from the dado to the spring of each aisle.
 // The south door interrupts the paintings between the two sets of bays.
 const lowerWalls = [
  [-1, -23.6, [Fresco.prophets, Fresco.mirian, Fresco.pillar, Fresco.prophets, Fresco.apocalypse,
   Fresco.prophets, Fresco.prophets, Fresco.mirian, Fresco.pillar]],
  [1, -23.6, [Fresco.apocalypse, Fresco.zodiac, Fresco.prophets]],
  [1, -4.72, [Fresco.pillar, Fresco.prophets, Fresco.mirian, Fresco.prophets, Fresco.prophets]],
 ];
 for (const [side, start, slots] of lowerWalls) {
  const end = side < 0 || start > -5 ? 23.48 : -7.35;
  const bay = (end - start) / slots.length;
  for (let i = 0; i < slots.length; i++) {
   const center = start + (i + .5) * bay;
   wallPanel(slots[i], side * 11.786, center, bay - .055, 1.53, 4.76, -side, 0);
   wallPanel(Fresco.border, side * 11.784, center, bay - .029, .70, .83, -side, 0, .12, .59);
   wallPanel(Fresco.border, side * 11.784, center, bay - .028, 6.29, .65, -side, 0, .67, .95);
  }
 }
 for (const side of [-1, 1]) {
  for (const [left, right, slot] of [[4.2, 8.31, Fresco.prophets], [9.68, 13.45, Fresco.apocalypse],
   [13.5, 16.32, Fresco.prophets], [17.68, 21.46, Fresco.prophets], [21.52, 23.6, Fresco.pillar],
   [-17.78, -13.7, Fresco.prophets], [-12.30, -8.43, Fresco.pillar]]) {
   wallPanel(slot, side * 6.146, (left + right) / 2, right - left, 10.01, 3.53, -side, 0);
   wallPanel(Fresco.border, side * 6.144, (left + right) / 2, right - left, 9.27, .74, -side, 0, .67, .96);
  }
  wallPanel(Fresco.prophets, side * 3.89, 23.76, 3.44, .75, 5.15, 0, -1);
  wallPanel(Fresco.border, side * 3.89, 23.755, 3.44, 5.9, .83, 0, -1, .67, .95);
  wallPanel(Fresco.prophets, side * 8.65, 23.76, 5.66, 1.15, 5.85, 0, -1);
  wallPanel(Fresco.border, side * 9.15, -24.77, 4.68, 1.05, 5.62, 0, 1);
 }
 wallPanel(Fresco.apocalypse, 0, 23.74, 5.3, 9.98, 5.6, 0, -1);

 // Donor paintings on two faces of the southwest dome pier.
 wallPanel(Fresco.mariam, 6, 4.843, 1.55, 1.23, 3.28, 0, 1);
 wallPanel(Fresco.alexander, 5.157, 4, 1.55, 1.23, 3.28, -1, 0);
 for (const x of [-6, 6]) for (const z of [-8, 4, 14]) {
  if (x !== 6 || z !== 4) wallPanel(Fresco.prophets, x, z + .843, 1.42, 1.23, 3.28, 0, 1);
  wallPanel(Fresco.border, x, z + .845, 1.42, 4.51, .48, 0, 1, .68, .96);
  wallPanel(Fresco.pillar, x, z + .843, 1.41, 4.99, 3.38, 0, 1);
 }

 // The open upper tier remains visible from below, with the gilded blue ceiling
 // set inside the existing Pillar canopy.
 painting(Fresco.canopy, (u, v) => [4.65 + (u - .5) * 2.72, 5.443, 8.4 + (v - .5) * 2.72], [0, -1, 0]);
 for (const [nx, nz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
  for (const offset of [-1.19, 1.19]) {
   wallPanel(Fresco.prophets, 4.65 + nx * 1.369 + nz * offset, 8.4 + nz * 1.369 - nx * offset,
    .31, 3.04, 1.21, nx, nz, .08, .93);
  }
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
   wallPanel(Fresco.border, side * 7.942, z, radius * 1.95, 5.40, .20, -side, 0, .7, .97);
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
 wallPanel(Fresco.border, chapelX - 1.47, chapelZ, 2.75, 2.737, .20, -1, 0, .68, .97);
 profile("trim", chapelX, chapelZ, [[1.16, 3.0], [1.12, 3.23], [.85, 3.53], [.55, 3.77],
  [.20, 3.95], [.16, 4.03]], 12);
 box("gold", chapelX, 4.20, chapelZ, .09, .46, .09);
 box("gold", chapelX, 4.26, chapelZ, .08, .08, .33);
 profile("gold", chapelX - .81, chapelZ, [[.03, 1.64], [.14, 1.68], [.165, 1.74], [.147, 1.76]], 12);
 cylinder("dark", chapelX - .81, 2.22, chapelZ, .013, .013, .94, 6);
 flame(chapelX - .81, 1.74, chapelZ, .087, .003, .29);

 // Narrow carved icon stands and gilded tempera at the heads of the aisles.
 for (const [x, z, tile, name] of [[-8.10, -8.14, Fresco.pillar, "NorthIconStand"],
  [9.35, 2.78, Fresco.canopy, "SouthIconStand"]]) {
  box("trim", x, .20, z, .79, .40, .52, name);
  box("dark", x, .62, z - .08, .14, .53, .16);
  box("dark", x, 1.33, z, .83, 1.17, .18);
  wallPanel(tile, x, z + .095, .64, .87, .87, 0, 1);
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

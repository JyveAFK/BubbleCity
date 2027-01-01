# BubbleCity design

A procedurally generated cyberpunk city to drive through, built in Godot 4.8. Looming
skyscrapers with gothic buildings in between, cables strung high over the roads, a layout
that mixes ordered grids with big roads cutting across at odd angles, roundabouts and traffic
lights, alleys through the blocks, and a storm drain under it all that you can get down into.

It is the city for a night-shift pizza delivery game: the player makes courier runs through
the night, and dawn ends the session. **This project covers the city generation only**; the
delivery game, the dawn break and the city changing between nights are later work, and the
design only leaves hooks for them.

Decided (Jyve, 2026-12-18):

- Courier runs (pizza delivery, night shift). Dawn ends a session.
- The city goes on forever.
- Getting around: walking, bicycle, hoverbike and cars. A new car controller using the
  rolling ball method. Walking, the bicycle and the hoverbike fit the small spaces (sewer,
  alleys, stairs); cars do not.
- Traffic can be crashed into for damage, but traffic and damage are a later milestone.
- Night for most of the time; dawn marks the end of a session.
- Desktop first. Web and phones too since 2026-12-27 (Jyve), with a lighter picture and touch controls; see "Web, phones and touch (as built)".
- Districts are never built by hand: every value (block size, height, type...) can be
  overridden in the inspector or from scripts, plus a height texture that raises building
  heights in some areas.
- Terrain (Jyve, 2026-12-19): gently sloping hills from
  [NoisyTerrain](https://github.com/JyveAFK/NoisyTerrain), with the ground itself lifted
  (roads, blocks, sewer and subway all follow it). **But the city is built flat first**, so
  the layout of streets and buildings can be judged on its own; the hills come in their own
  milestone (M4) once that structure is settled. See 3.6.
- M1 is an infinite, streamed city with a floating origin that can be explored by flying
  around (Jyve, 2026-12-19), so the city can be checked for coherence far from the start
  before any detail goes in. See 5 and 11.
- Water, coasts and what lies past the city (Jyve, 2026-12-19), with Seattle as the template:
  a water level, lakes and islands, and per direction (N / S / E / W) the distances where
  farmland, plains, desert, mountains or water begin. The city is biggest around the start
  and wears out into villages and open, playable terrain. Hills and mountains are set by
  values too. Presets hold the values, and any of them can be overridden. See 3.7.
- Roads are always wet. The hoverbike can go anywhere, drains included.
- Style: cyberpunk with a hint of fantasy (Shadowrun-like in spirit).
- Code: VehicleControllers' type prefixes plus explicit types, e.g.
  `var intHealth: int = 100`, never `:=`.
- Seed and time: the seed starts at 1 and stays the same from launch to launch until the player
  changes it on the title screen (Jyve, 2026-12-26; before that it was the time of the launch). The
  seed before the last change can be brought back. The time-of-night picker also offers a full night and machine time ("Night and dawn (as built)").
  A "Middle of the day" choice (overcast daylight) was added after M2 for looking at the
  city in daylight; it is under Explore on the title's New game screen.
- The Sun and WorldEnvironment are nodes in the scenes (with a shared environment
  resource), so they can be edited there; the time of night only sets their colours and
  the light's angle.

This is a living document. Open questions are listed at the end.
M0, M1, M2 and M3 are written; what was built and how it differs from the plan is noted at
the end of section 12.

## 1. Reference reading

**Picture 1 ("Golden Triangle" render).** Neighbourhoods of plain rectangular blocks, each
neighbourhood's grid at its own angle. A few wide roads cut straight across several
neighbourhoods at diagonals and meet at sharp, many-armed junctions. Where a diagonal crosses
a grid, the blocks along it are cut into triangles and trapezoids, but the buildings inside
stay square to their own grid. Each block holds several buildings of different heights.

**Picture 2 (Barcelona, Sant Antoni / Raval).** Two clear styles side by side:

- *Eixample*: a strict grid of square blocks with chamfered (cut) corners, so every crossing
  is a small octagonal plaza. Buildings ring the block edge with courtyards inside. A big
  landmark (the market hall) can take a whole block.
- *Raval / old town*: narrow, irregular streets, small blocks of mixed shapes, little plaças
  where several streets meet, and a tree-lined boulevard (the Rambla) running through.
- Long avenues (Paral·lel, Ronda) form the borders between the two.

Together these give the core rule for the generator: **a district picks a street style and a
grid angle; big roads run along district borders and across districts; buildings follow
their district's grid even where a road cuts across at an angle.**

## 2. Pillars

1. **Readable but surprising.** Mostly grid you can learn, broken by diagonals, roundabouts
   and alleys that make routes interesting.
2. **Seeded and stable.** One master seed makes the whole city. Every district (cell) and
   block has a stable address, so it can be overridden by hand without changing anything
   else.
3. **Cheap where nobody is looking.** Traffic, lights and detail only run near the player.
4. **Placeholders first.** Every building, prop and vehicle has a built-in placeholder made
   in code, with a resource of slots to swap in real models later (the SolarPunkGlider
   `FarmProps` / `FarmPlaceholders` pattern).

## 3. World structure

```
Region (3.7: water level, lakes, city size, per-direction bands, hills and mountains)
 └─ decides for any (x, z): land or water, city or which band, base ground height
City (master seed)
 └─ District cell (Voronoi cell, stable id Vector2i)
     ├─ style, grid angle, block size, height profile, POI, overrides
     └─ Block (stable id: cell id + grid coordinate Vector2i)
         ├─ Lots (buildings, plaza, park, sewer access...)
         └─ Alleys (cut through some blocks)
Road graph (arterials, diagonals, streets, alleys) + junctions
Sewer graph (coarse, under the road graph)
Subway network (2 km station grid, lines under the main roads, below the sewer)
Ground height (flat until M4, then the region's base height plus NoisyTerrain hills: one
height function for everything)
```

### 3.1 Seeds

- `master_seed` (int) on the city settings.
- Each system draws its own sub-seed from the master: `layout`, `buildings`, `cables`,
  `traffic`, `sewer`. Changing how buildings are picked never moves a road.
- Each cell's seed is `hash(master_seed, layout, cell_id)`, each block's is
  `hash(cell_seed, block_id)`. Nothing depends on the order things were generated in, so an
  override in one cell changes only that cell (and the shared border roads, see 3.3).

### 3.2 District cells (Voronoi)

- Cell centres come from a **jittered grid**: one point per square of `cell_size` (start
  around 400 m), offset randomly inside its square. The square's coordinate is the cell id,
  a `Vector2i`, the same addressing as `NoiseTerrainCellOverride.cell` in SolarPunkGlider.
  This keeps ids stable no matter what any other cell does.
- Voronoi over those points gives the district polygons. (Godot has
  `Geometry2D` helpers for clipping; the Voronoi itself is small enough to compute directly
  from the jittered grid's 3x3 neighbourhood per cell.)
- A low-frequency noise (or distance from one or two "downtown" points) picks each cell's
  **style** and **height profile**, so styles cluster into neighbourhoods rather than
  scattering at random.

District styles (first pass, all placeholders):

| Style | Streets | Blocks | Buildings |
| --- | --- | --- | --- |
| Corporate core | wide grid | large, few lots | skyscrapers 120 to 350 m, plazas at their feet |
| Eixample grid | regular grid, chamfered corners | square, perimeter buildings, courtyard | 6 to 12 storey, the odd tower |
| Gothic quarter | irregular (jittered grid, bent streets) | small, mixed shapes, many alleys | gothic townhouses, a cathedral or two, low |
| Mixed fringe | grid with some bends | medium | mid-rise, warehouses, a few towers |
| Open / plaza | none or a few paths | one big lot | park, market hall, POI |
| Waterfront (on the shore, 3.7) | waterfront road plus short streets down to the water | long, cut by the shoreline | piers, warehouses, port cranes, ferry terminal, the odd tower |
| Industrial area (inland of the shore, 3.2) | wide plain grid | very large lots, 70 m | warehouses (8 to 14 m), the odd factory block (18 to 34 m), container yards; no towers. Picked within about 900 m of water in 3x3-district patches (so it sits behind the waterfronts), plus rare inland patches where the city is thin; never in the dense middle |
| Suburb (placed only) | plain grid, streets 9 m | long and narrow, about 72 by 180 m, two plots deep | single-storey houses in yards with a garage and driveway, some pools and fences; about one plot in 25 a shop |
| Keys homes (placed only) | the same, streets 8 m | about 51 by 130 m, small plots | small wooden homes on stilts, porch, outside stairs, the car underneath; about one plot in 25 a shop |

### 3.3 Roads

Road classes:

| Class | Lanes | Where | Junction control |
| --- | --- | --- | --- |
| Arterial | 2 + 2, median | along chosen district borders (Voronoi edges) | lights or roundabout |
| Diagonal avenue | 2 + 2, median, trees / pillars | a few long straight lines across many districts | lights or roundabout |
| Street | 1 + 1 | each district's own grid, clipped to the district | give way, or lights where it meets an arterial |
| Alley | 1, no pavement | cut through some blocks | none (give way) |

Steps:

1. **Diagonals first.** Long straight avenues that ignore district borders, like
   Barcelona's Diagonal or the cutting roads in picture 1. Because the city never ends,
   they come from a much coarser jittered grid of "avenue regions" (around 3 km): each
   region seeds 0 to 2 lines, each running across that region and its neighbours, so a
   diagonal stretches several kilometres and then ends at a big junction or roundabout.
   Any chunk can work out which diagonals cross it by checking the nearby regions only.
2. **Arterials** follow Voronoi edges, but not all of them: enough to make a connected
   network with no dead ends, with some edges dropped so not every district is ringed.
   Edges are straightened or gently curved so they don't zigzag.
3. **District streets**: each district lays its grid at its own angle and block size,
   clipped to its polygon and cut by any arterial or diagonal crossing it. Streets end at
   the arterial (a T junction) or, at random, carry on across it.
4. **Junction merge**: points closer than a few metres merge, very short edges collapse,
   very sharp angles get trimmed, so there are no slivers of road.
5. **Junction control** by what meets there:
   - 5 or more arms, or two big roads at an awkward angle, with room: **roundabout**.
   - Arterial or diagonal crossing anything bigger than an alley: **traffic lights**.
   - Street with street: give way / all-way stop (Eixample corners are chamfered).
6. **Alleys**: a block over a set length may be split by a one-lane alley, straight or
   with one dog-leg, always square to the district grid.

The output is a plain data graph (nodes, edges with class, width and lanes, junction type),
kept separate from the meshes, so the map tool, traffic, sewer and meshing all read the same
data.

### 3.4 Blocks and lots

- Blocks are the faces of the road graph inside a district, shrunk by half the road width
  plus a pavement (`fltPavementWidth`, 4.2 m; 3 m until 2026-12-27).
- Lots are cut **on the district grid**, not the block's outline: a block clipped by a
  diagonal still has square lots, and the leftover triangle at the cut becomes a small
  plaza, a kiosk, a car park, a sewer access or a tree.
- **The leftover corners (as built)** (Alan's idea, 2026-12-30; checked outside Godot, not run in it): what an avenue leaves of a
  lot (`LotType.KIOSK`) was a plain glowing box. By its size it is now ventilation plant with a steaming stack (under 45 m2, or with no
  street in front), a news stand, a barber or a coffee shop, or from 150 m2 and 11 m of front a row of shops, a restaurant, or in about two
  districts of three with one that large, a police station with a car on the pavement outside. Each people's light is the trim's and
  the signs'. No new materials or shaders; 500 to 2,000 triangles each, nearly all in "details". `CityKiosks`, `CityKioskMesh`.
- Each lot gets a type from the district's height profile and the block seed: skyscraper,
  mid-rise, gothic, low shop, courtyard, plaza, empty.
- A lot with no tall building, set back from an arterial and close to an alley, is a
  **sewer access candidate** (see 7).
- **Gaps between buildings** (as built, Jyve 2026-12-27): `CityDistrictStyle.fltBuildingGap`, wall to wall, for each style: 3 m, wide
  enough to walk or ride through, but 1.3 m in the Eixample and gothic quarter, whose lots are narrow. Buildings give up the room at
  their sides and back, never on the street, and only once everything else has its place (`CityLayout._widen_gaps`), so changing it
  moves no building, landmark, garage or drain. Whole landmark districts and walled blocks keep their own spacing.

### 3.5 Overrides

Two override resources, both in the same style as `NoiseTerrainCellOverride`:

**`CityCellOverride`** (one per district):

- `cell: Vector2i` (the address)
- any of: `style`, `seed` (re-roll just this cell), `grid_angle_degrees`, `block_size`,
  `height_min` / `height_max`, `skyscraper_chance`, `alley_chance`
- `poi` (a POI type or scene to place here)

**`CityBlockOverride`** (one per block):

- `cell: Vector2i` plus `block: Vector2i` (the block's coordinate on its district grid)
- any of: `block_type`, `lot_size`, `height_min` / `height_max`, `lot_types`,
  `no_tall_buildings`, `sewer_access`, `plaza`

No districts are built by hand: everything is tuned through values. Every value the
generator reads (size, height, type of a block or district) can be overridden, either in the
inspector or from a script:

- **Inspector**: the city settings hold an array of each override resource.
- **Script**: the same resources can be made and added in code
  (`CityGen.add_cell_override(resCellOverride)`), and a `CityOverrideProvider` script can be
  set on the city to return overrides for any cell id it is asked about, which suits rules
  like "every cell along this line is gothic" in an endless city. Overrides are applied the
  first time a cell is made, and remade cells pick them up again.
- **Height texture**: an optional `height_map` texture (a painted image or a
  `NoiseTexture2D`), tiled across the endless city at a set scale (`height_map_metres`),
  that raises building heights where it is bright, so some areas of the city tower over
  others. It only changes building heights; the ground itself comes from the terrain (3.6).

The city settings hold the arrays and the texture. A debug overlay (and the map tool) prints every
cell id and block id, so you can see what to type into an override. Block ids stay valid as
long as that district's grid angle and block size don't change.

### 3.6 Terrain: gentle hills (M4, after the flat city)

Until M4 the ground is flat (height 0 everywhere), so the street and building layout can be
looked at and tuned on its own. Everything is written to ask one function for ground height
from the start (`CityGen.ground_height(x, z)`, returning 0 for now), so switching the hills
on later changes no layout code.

**Source.** [NoisyTerrain](https://github.com/JyveAFK/NoisyTerrain)'s `addons/noise_terrain`
is copied in (converted to the coding rules as it comes in, like SolarPunkGlider code; it was
made in Godot 4.5.1, so check it in 4.8 when it arrives). What the city uses from it:

- **`NoiseTerrainSettings` as the height function.** A small subclass,
  `CityTerrainSettings`, overrides `_noise_height()`: inside the city, gentle hills only;
  the water, lakes, dunes and mountains come from the region's bands and values (3.7), which
  reuse NoisyTerrain's own lake, ridge and dune noise. Heights come only from world position and seed, are safe on
  worker threads, and can be asked for any spot in any order, which is exactly what the
  per-cell, on-demand city needs. Starting values: about 30 m between hilltop and valley
  over about 2 km, plus a 6 m ripple over about 600 m, so most slopes stay under 5% and
  hardly any pass 8%. A map tool check reports the steepest road in an area.
- **`NoiseTerrainCellOverride`** for hand-tuned ground by value, not by hand-building: a
  height texture in ADD mode for one big hill, REPLACE for a flat basin, per 4 km terrain
  cell. A per-district `ground_scale` (0 = flat, 1 = normal hills) in `CityCellOverride` and
  per district style (the corporate core sits on flatter ground, the gothic quarter on the
  steepest), blended over about 100 m from the district border so there is never a step.
- **The `NoiseTerrain` node** draws the ground only far out, past the city's own built
  chunks: the horizon, a safety net, and the playable land past the city (3.7). Water on
  at the region's `water_level`, trees on outside the city; sunk about 1 m inside the
  built ring so it never shows through the city's ground. Its floating origin becomes the
  one floating origin for the whole game (its `shift_distance` set to the city's ~2 km; the
  city moves its nodes on `origin_shifted`), so there are never two origins fighting.

**Roads.** The road graph stays 2D; heights are added when it is meshed.

- Every node and every sample along an edge (about every 5 m) takes the ground height, so
  roads follow the hills. Because the hills are this gentle, no smoothing is needed and road
  and ground always agree.
- A road is level from kerb to kerb (a slight crown only). Where the ground slopes across
  it, the pavements take up the difference, then a low wall or steps at the lot line.
- Junctions are a flat plane at the node's height, and approaches blend into it over a few
  metres; roundabouts stay nearly level (under 3%).
- Target grades: streets up to 8%, arterials and diagonals up to 5%. Where a stretch is
  steeper, the road is cut in (retaining walls) or built up (an embankment) along it, and
  alleys may turn into stairs, which suits walking and bikes.

**Blocks and lots.**

- The ground inside a block follows the terrain. Each lot gets a flat pad at its kerb
  height; a building stands on the lowest corner of its footprint, with its base walls
  carried down so nothing floats. Steep lots step into terraces with retaining walls and
  steps; courtyards and plazas are terraced the same way.
- The gothic quarter on a hill is the classic look: stepped streets, stair alleys, the
  cathedral on the top.

**As built (2026-12-23).** Rather than cuttings per road, the hills themselves are cut back to
a single limit (`fltRoadGradeMax`, 8%), so arterials are not held to 5%. Buildings on lots that
rise more than 1.2 m step up in up to four terraces; courtyards still slope. The far
ground is `CityFarGround`'s own coarse mesh, not the `NoiseTerrain` node.

**Terraced plazas (as built, 2026-12-30).** A plaza that rises 0.6 m or more is level terraces, about
1.2 m apart in height and at least 6 m deep, square to one of its edges where the slope allows
(`world/city_plaza_mesh.gd`). Each stands on the block's slab, as high as the highest ground under it,
so it is flush with the pavement uphill and has a wall downhill, with a 0.45 m wall on top where the
drop is that much. Steps are cut back into the higher terrace, with a ramp (1 in 7, up to about 1 in 4
where it is tight) beside them if there is room, and lamps at their heads. Plazas under 80 square
metres, partly in water, or with something else on them (a landmark, a highway) still slope.

**Sewer.** Depths are measured from the street above.

- Tunnels stay 8 to 15 m under the street but must also fall gently so water drains, so they
  follow a smoothed version of the ground. Where the ground drops faster, a drop chamber
  (stairs or a ramp down) keeps them in the band.
- Open flood channels are placed where trunks cross valleys (low ground), which is where
  real ones would be. Trench entrances are dug from their own lot's pad.

**Subway.** It needs the gentlest grades of all (up to about 3.5%) and must stay below the
sewer.

- Each station's track level is the lowest ground along its own line segments (to the next
  stations either way), minus 22 m. Between stations the track runs straight from one level
  to the next, so it is always at least 22 m under the ground, below the sewer, and never
  steep. Each station can work this out from its own neighbours, so it stays per-cell and
  stable.
- Stations on hills end up deeper below the street, with longer stairs and escalators.

**Look (with M9).** Water runs downhill along the gutters, and puddles only gather on the
flatter stretches and in dips (the wet road shader reads the slope).

**Trees (Jyve, 2026-12-19).** Placeholder trees come in with M4, from NoisyTerrain's own
tree placeholders, on the city's green areas (parks, the shore park band, lawns left on
shore districts, courtyards with grass). Not every green area gets the same: each one picks
a cover from its id and the seed, so it stays the same every visit:

- some fully covered (a small wood),
- some with trees only round the edges (a ring along the paths and kerbs),
- some with just one or two trees,
- some with none (open lawn).

**To do when M4b starts (Jyve, 2026-12-22): trees and bushes are per-cell MultiMesh kinds.** Add them to `CityInstanceKinds` (one mesh per tree or bush type, with a draw range) and place them from the mesher with `CityMeshBuilder.instance()`; see section 5, "Per-cell MultiMeshes". Not done yet.

Trees keep off footpaths, roads and car parks, and stand on the ground height like
everything else once the hills are on. Outside the city, NoisyTerrain's own trees carry on as
they are.

### 3.7 Region: water, coasts, city size and what lies beyond

Seattle is the template: downtown right on the shore, a working waterfront and port, long
north-south lakes inside the city, islands across the water, and hills and mountains on the
horizon. The aim is to make maps like that (a city by a big lake or among islands, or on a
sea with lakes scattered around) from values alone.

**One function, decided first.** `CityRegion.sample(x, z)` answers, for any spot, from the
seed and the settings only: land or water, which band it is in (city, farmland, plains,
desert, mountains, water) and how far into it, the city density, and the base ground height.
Like everything else it can be asked about any spot in any order on a worker thread, so the
endless streaming and the floating origin are unchanged. Water has to be known **before**
the districts and roads are laid out, so this layer comes in M1, not with the hills in M4.

**Water level.** One `water_level` for the whole world. Anywhere the base ground is below it
is water. Lakes, coasts and islands all come from the base ground dipping under that one
level, which is how NoisyTerrain already works (`sea_level`, lake noise), so its code is
reused. Raising or lowering the level floods or drains the low ground.

**Bands per direction.** Each of north, south, east and west has a `CityRegionEdge`
resource with a distance from the start (metres) for where each band begins:

| Value | Meaning |
| --- | --- |
| `farmland_at` | farmland begins (fields, farm buildings, the odd village) |
| `plains_at` | open plains begin (grass, scattered villages) |
| `desert_at` | desert begins (NoisyTerrain's dunes in dry ground) |
| `mountains_at` | mountains begin (see hills and mountains below) |
| `water_at` | the land drops below the water level (sea or a huge lake) |
| `blend_width` | how far one band fades into the next |

0 means "not used". Each band runs from its own distance to the next distance that is set,
and the last one carries on forever. If every value is 0 the city goes on forever in that
direction, as before. Farmland, plains and desert at 0 but water at 2000 gives the city, then
ocean from 2 km out.

- **Smudged borders.** The distance is warped by noise (`edge_noise_metres`,
  `edge_noise_scale`) before it is compared, so the coast gets bays, headlands and spits
  (Elliott Bay, Alki Point) and the edge of the farmland wanders instead of running straight.
- **Corners.** Where two directions both have bands (say water to the west and mountains to
  the north), the spot takes the band of whichever direction it is further into, and the
  same noise bends the line between them.
- **Islands in the sea.** Inside a water band, `island_chance` and `island_size` lift some
  ground back above the water, like Bainbridge or Mercer Island.

**City size.** `city_radius` sets how far the city reaches from the start, and
`downtown_radius` how big the tower core is. Density falls from the core outwards: corporate
core, then the mid-rise styles, then a fringe that thins out (`fringe_width`). The city also
thins out ahead of the first band that is set in each direction, so it never stops dead at a
field. Past the city, `village_spacing` and `village_size` place villages (a few blocks of
low buildings round a crossroads) in farmland and plains. Arterials that reach the edge carry
on as country roads and highways to the villages and beyond.

**Lakes.** Both kinds, as Jyve asked:

- **Random**: lake noise, stretched along an angle (`lake_stretch`, `lake_angle_degrees`) so
  lakes come out long and narrow like Lake Washington and Lake Union, with `lake_chance` and
  `lake_size`. Works inside the city and out.
- **Placed by values**: `CityWaterOverride` resources in the same style as
  `NoiseTerrainCellOverride`: a position, size, rotation and a shape texture, in ADD mode (dig
  a lake or channel) or REMOVE mode (fill water back in, for an island or a land bridge).
  They can also come from a script, like the other overrides (3.5).

**Hills and mountains.** All set by values, so the land can roll from gentle hills through
foothills to mountains, or go straight from flat plains to a steep wall:

| Value | Meaning |
| --- | --- |
| `hills_start_at` | distance from the start where hills begin (0 = everywhere, as in 3.6) |
| `hills_full_at` | where they reach full size (they ramp up in between) |
| `hill_height`, `hill_size` | how tall and how wide the hills are |
| `hills_have_buildings` | if off, the city doesn't build on hilly ground above `hill_build_max_slope`: it becomes parks, woods and the odd house, like a green ridge between districts |
| `foothill_width` | per direction: how far before `mountains_at` the ground starts rising (0 = plains straight into mountains) |
| `mountain_height`, `mountain_steepness` | per direction: how high, and from rounded (0) to sharp ridged (1) |

**Mountain lakes** (`CityMountainLakes`, as built). Lakes and ponds up in the mountains, each
at its own height, so they are not part of the one water level above. `mountain_lake_chance`
(0 = none) and `mountain_lake_size` set them. Each 3 km square may hold one, on the most
level spot found in it, at least 600 m from city, farmland, plains and other water. The ground is
dug to a shallow bed with a beach that blends into the mountainside, and a bank on the downhill
side. `CityGen.mountain_lake_at(x, z)` gives the surface height, or NAN off the water. The random
lakes above keep out of the mountains.

Inside the city the hills stay within the grades in 3.6 unless these values say otherwise.

**Presets.** `CityRegionPreset` resources hold a full set of values. The city settings pick
one, and any value set on the settings overrides the preset. First presets:

- **Seattle**: sea from about 1.5 km to the west with islands, two long lakes to the east
  inside the city, hills inside the city, mountains far to the east.
- **Lake and islands**: the city on the shore of a big lake to one side, islands in it.
- **Sea with lakes**: coast on one side, land on the others scattered with lakes.
- **Inland**: no water bands, farmland then plains all round, mountains one way.
- **Endless**: no bands at all, the city goes on forever (the M1 test).
- **Miami**: coast to the east, a bay with small islands and a port, a long beach island beyond
  it, and a row of keys to the south, all joined by bridges. Inspired by the real place, not a copy.

**Placed areas and roads (as built, 2026-12-28).** A preset can also say roughly what goes where,
by values only; the seed still decides the districts, streets and buildings.

- Water overrides can be ellipses or rounded boxes, as water or as land.
- `CityAreaOverride`: a rounded box with a style, a people, a density and a street angle. Any
  value left at -1 stays as generated. Where areas overlap, the later one in the list wins.
- `CityRoadOverride`: an avenue through set points, straight between them, with a roundabout where
  legs meet. It bridges any width of water (`bridge_max_span` does not apply) and needs about
  60 m of land at each landing. Highways pass over it with at least 6 m of room.
- `pckHighwayKeepOut`: an outline the big loops and downtown highways keep out of. All of it counts
  as one region, so a loop runs along its edge and still meets the others at interchanges. Miami's
  covers downtown, the bay and the islands: its highways stay on the mainland, one passing
  behind downtown.
- `fltHighwayLoopSize`, `vc2HighwayLoopsAt`, `fltHighwayLoopsReach`: a closer highway network than the
  city settings', set out from a spot. Miami's loops are 6 km across, centred on its airport, so a ring
  of highway runs round the airport and a loop joins each side of it. Past the reach, loops are put
  together until they are about the usual size. Every highway of such a network has ramps at its
  middle where there is city; there are no downtown routes; giant walls keep the usual loops.
- `pckAirports`: where airports should be. Each goes by the nearest station to that spot where it
  fits, its runway along the streets if it can, and the next squares of the map have none. Miami's is
  in the middle of the mainland city, with warehouse districts (placed areas) round it.
- Airports and skyports keep clear of placed roads, which are never cut: Jyve found one running
  across a skyport (2026-12-28).

**Homes (as built, 2026-12-28).** Two styles, Suburb and Keys homes, never picked by the generator:
only a placed area or a district override gives them, so other regions are unchanged. On the Miami
map the suburbs are the mainland south of downtown (with two patches of shops and flats) and the row
of small islands; the big keys and the seven smaller ones have Keys homes.

- A `LotType.HOUSE` lot is the whole yard, and yards meet at the fence. The address is at the yard's
  edge by the pavement, so deliveries work as for any building; the house stands back from there
  (`CityHomes`, worked out from the lot, so mesh, trees and cars agree).
- Plots no house fits on, or with no street in front, are gardens. No alleys, towers, walled blocks or
  buildings over the road.
- The Keys homes' stairs and porch are solid, and so are the stilts: you can walk up to the door or
  under the house.

**Beaches (as built, 2026-12-29; tested in Godot in the cloud).** On a region preset with `fltBeachChance` over 0
(only Miami, 0.85) part of the open sea's coast is beach instead of seawall (`CityBeach`):

- Open sea: from the shore, at least about four of five ways out (straight out, 25 and 50 degrees to each side) must run
  on over water for `fltBeachSea` metres (3,000; Miami 5,000, as its bay is up to 4 km wide). Bays, rivers and lakes keep the seawall.
- The chance is rolled from slow noise along the coast (about 1.5 km), so a beach runs on through several districts.
- The sand is added over the water: no land, street or building changes. About 50 m (`fltBeachWidth`, 35 to 65 along the
  shore) slope down to the water, then on down to 2.2 m under it.
- Its height depends only on the spot, the seed and the preset, so districts agree at their borders, also districts of open water.
- No parapet along it: the footpath is a kerb's step above the sand, with a lamp every 36 m. Where a beach ends,
  and within 75 m of a bridge, the sand sinks away under the water and the seawall shows again.
- Piers, water garages and the ways out of the water keep off the sand. With the giant sea wall there are no beaches.
- You can walk, cycle and drive on it. The jetski grounds on it and can back off. A car more than about a metre down in the
  water is put back on the road.

**What water does to the city.**

- A district cell entirely in water is not built. Blocks in cells on the shore are cut at the
  waterline, and lots that end up too small become waterfront plazas or piers.
- A **waterfront road** follows the coast (like Alaskan Way), with a seawall, and shore
  districts take a **Waterfront** style: piers, warehouses, a container port with cranes, a
  ferry terminal (unused until ferries come).
- **Bridges** carry arterials and diagonals across water up to `bridge_max_span`: ordinary
  bridges over channels, long low floating bridges over lakes (like I-90 and 520). Land the
  roads can't reach is left to the hoverbike (and later, ferries).
- **Sewers** drain out to the water through outfalls in the seawall.
- **Subway** lines tunnel under water up to `subway_max_underwater`; past that, a line turns
  back at the shore.
- Cars that drive into the water sink and respawn on the nearest road (detail with M5).

**Out past the city.** Farmland, plains, desert and mountains are normal NoisyTerrain ground
that can be driven, ridden and flown over, not just a backdrop. NoisyTerrain's own cell
overrides can place a scene by hand out there, such as something in a hidden valley.

**Terrain types (as built, 2026-12-23).** Every district with no city has a type instead of
"No city": open country (city land too thin to build on), farmland, plains, desert, foothills,
mountains or water (`CityTerrainType`). It is finer than the band: ground raised at least 30 m
by a mountain band ahead is foothills, and at least 300 m is mountains, even where the band there is
still city or farmland. A district takes the type most of its dry sample points have, so a
lake in the mountains leaves it mountains. `CityGen.terrain_at(x, z)` answers for a spot and
`CityGen.cell_terrain(cell)` for a district, both from the region alone, so they can be asked
before anything is laid out. Nothing is placed by type yet; planned later (Jyve): very
occasional service stations off the highways, and single-lane roads from small communities
into the mountains to a lone farm, building or point of interest.

**Flat first.** While the city is flat (M1 to M3), the region only decides land or water,
bands and density: city land is at height 0, and the water surface sits a little below it
behind a seawall. The base height, hills and mountains switch on with M4.

## 4. Buildings, cables and look

- **Placeholders** built in code with the box, tri and cone helpers from SolarPunkGlider's
  `FarmPlaceholders`, in a new `CityPlaceholders`, with a `CityProps` resource of slots
  (meshes or scenes, picked from the seed) like `FarmProps`:

  | Slot | Placeholder |
  | --- | --- |
  | `skyscrapers` | stepped glass and concrete towers, 120 to 350 m, setbacks, roof antenna |
  | `midrise` | 6 to 12 storey slabs, perimeter blocks with a courtyard |
  | `gothic_townhouses` | narrow, steep roofs, pointed windows, small spires |
  | `gothic_landmarks` | cathedral / chapel with buttresses and a tall spire |
  | `shops` | 1 to 3 storey, shutters, awnings |
  | `kiosks_props` | kiosks, vents, water tanks, billboards |
  | `building_material` | for placeholders and meshes without one |

- **Windows** as a shader on the placeholder walls (lit at random from the seed) rather than
  geometry, so towers stay cheap.
- **Cables**: catenary curves strung across roads between facing buildings, 15 to 60 m up,
  denser in the gothic quarter and alleys, sparse over arterials. Built per road segment
  from the `cables` seed, as one mesh per chunk.
- **Night** for the whole session: fog, **always-wet roads** (a wet road shader with
  puddles and neon reflections), neon signs as emissive placeholders. Dawn light only at
  the end of a session.
- **Style: cyberpunk with a hint of fantasy** (Shadowrun-like in spirit): corporate glass
  towers and arcologies next to old gothic stone, and magic living alongside the tech. For
  the placeholders that means a few fantasy touches mixed in: glowing runes and wards on
  gothic doorways, talisman and herbalist shops among the noodle bars, stained glass lit
  like neon, gargoyles on the cornices, and an occasional landmark that is plainly arcane
  (a floating-stone spire, a tree grown through a tower). A `fantasy_amount` setting per
  district style (and overridable per cell) sets how much shows: low in the corporate core,
  high in the gothic quarter. Extra `CityProps` slots: `arcane_shops`, `arcane_landmarks`,
  `gothic_details` (gargoyles, rune signs).

## 5. Streaming and performance

- **The world never ends** (the city itself may thin out into the region's bands, 3.7), so nothing is generated for "the whole city". Layout data
  (districts, roads, blocks, lots, sewer) is generated **per district cell on demand**,
  from that cell's seed and its 3x3 (diagonals: the avenue regions) neighbourhood only, and
  cached. A cell's result never depends on which cells were made first, so walking away
  and back gives the same city.
- Border roads shared by two cells are made from both cells' ids in a fixed order, so both
  sides agree without talking to each other.
- **Floating origin** (from M1): far from the start, float precision makes the world jitter.
  When the player (or the fly camera) is more than about 2 km from the origin, everything
  shifts back so the player is near zero again. The city's own coordinates stay in whole
  cells plus a local offset (integer cell x/z and a float inside the cell), so a position a
  thousand kilometres out is as exact as one at the start. A `CityOrigin` node owns the
  shift and emits `origin_shifted(offset: Vector3)` with a `shift_distance` export, the
  same shape as NoisyTerrain's, so in M4 one of the two can hand over to the other without
  changing anything that listens (3.6).
- Cells and their meshes far behind are freed; cell overrides still apply when the cell is
  made again.
- **Meshes** are built per chunk in rings around the player, nearest first (from M1 the
  chunks are the district cells themselves, about 400 m, so nothing is clipped across chunk
  edges),
  behind the SolarPunkGlider-style loading cover for the first ring. Generation runs on a
  worker thread with a per-frame budget for adding nodes, so flying fast never stalls a frame;
  the ring radius grows with camera height so the view from high up is filled too.
- **The M1 blockout** is what streams first: flat road ribbons coloured by road class,
  pavements as raised slabs, roundabout discs, block slabs tinted by district style, and one
  box per lot sized from the height profile and height texture. It is cheap enough that the
  ring can reach several kilometres, and later milestones swap each piece for the real mesh
  in the same chunk slot (roads in M2, buildings in M3).
- Distant chunks use merged low-detail boxes; Godot visibility ranges handle the switch.
- Building meshes of a type share materials so they batch; props use `MultiMeshInstance3D`.
- **Per-cell MultiMeshes (Jyve, 2026-12-22).** Many identical copies of one mesh are not baked into the
  cell's surfaces: the mesher calls `CityMeshBuilder.instance(kind, transform, colour)`, the worker keeps the
  transforms in `CityInstances` (a float buffer per kind), and `CityChunk` makes one `MultiMeshInstance3D`
  per kind as a child of the chunk. They move with the floating origin, leave the scene and come back with
  the chunk in the cell cache, and one kind's all-or-nothing culling only ever spans one 400 m cell
  (cross-cell MultiMeshes would need rebuilding as cells stream). Meshes and ranges per kind:
  `CityInstanceKinds`. Done so far: containers (colour per instance) and highway lamps. Traffic signals were
  tried and left baked: pole, arm and head x3 lit lamps is five kinds a cell for about 200 instances, which cost
  more draw calls than it saved. For ModelOverride, swap a kind's mesh by id and every cell follows.

## 6. Traffic (later milestone)

The first part is built: see "Traffic (as built, part 1)". What follows is the plan it came from.

Moved after the city generation work (M10). The road graph keeps lanes and junction types
from M1, so traffic can be added without changing the generator. Cars can be crashed into
and cause damage; the damage model is designed with it.

- A **lane graph** built from the road graph: lanes along each edge, connectors through each
  junction (which lane can go where).
- **Light traffic, short loops.** Most cars circle one block or a few neighbouring blocks,
  so their route is a short closed loop known in advance. A few run longer loops along
  arterials and diagonals.
- **Only near the player**: cars exist within about 300 m (an option), spawn out of sight,
  and despawn when far away or out of sight. Nothing is simulated elsewhere.
- **Lights run from the clock**: each light's phase is a function of game time and its
  junction seed, so it is always right without being simulated far away.
- Cars are kinematic path followers, not physics bodies: speed eases toward the limit, slows
  for the car ahead, stops at red, gives way at roundabouts by checking the circulating
  lane. If the player hits one it switches to a simple physics body and both take damage.

## 7. Sewer / storm drain

- A **coarse graph**, built on the district graph, not the street grid: a trunk drain
  under each arterial and diagonal, branch tunnels into each district, chambers where they
  meet. Depth 8 to 15 m. Generated per cell like the roads, so it goes on forever too.
- **Small spaces**: the tunnels are sized for walking, the bicycle and the hoverbike
  (pipes about 3 to 4 m across, chambers bigger), **not cars**. A car can get no further
  than the top of an entrance.
- **Open areas**: a few open concrete channels (like an urban flood channel) where a trunk
  comes up to the surface between districts.
- **Access points** placed on lots marked as candidates (3.4): back from a main road, near an
  alley, on a lot with no skyscraper. Big ones are the trench entrances below; small ones
  are stairs down from an alley, or grates. The hoverbike can go anywhere in the drains, trunks and branches alike.
- **Entrance look** (from Jyve's reference photo): a deep, open concrete trench sunk into the
  city between buildings, about 8 to 12 m deep and as wide as a street, with sheer stained
  concrete walls, safety railings and fencing along the top edge at pavement level, a
  ramp running down one end to the floor, and a large round outfall pipe (about 3 m) in the
  far end wall that is the way into the tunnels. The floor is rough concrete slabs with a
  shallow water channel down the middle. As a placeholder kit piece: `drain_entrance`
  (trench walls, railings, ramp, end wall with pipe mouth, floor with water strip),
  sized to fit one lot or a row of lots, long axis on the district grid. A barrier at the
  top of the ramp lets bikes and people through but not cars.
- Tunnel sections are a small kit (straight, bend, T, cross, chamber, stairs, ramp,
  outfall) placed along the graph, with collision.
- Overridable per cell like everything else (`sewer_access`, no tunnels here).
- For deliveries the drains are **shortcuts**: on foot or by bike they cut across districts
  more directly than the roads.

## 8. Subway

Below the drains, a metro network: deeper, straighter and sparser than anything above.

- **Depth** (as built: platforms 34 and 48 m down, see "M8 subway (as built)"): tunnels and stations about 20 to 30 m down, always below the sewer (8 to 15 m),
  so the two never collide; only the entrance shafts pass the sewer level, and they keep
  clear of drain tunnels.
- **Stations about every 2 km.** Like the districts, they come from a jittered grid (2 km
  squares), so the network goes on forever and each station has a stable id (`Vector2i`).
  Each station snaps to the nearest big junction on an arterial or diagonal inside its
  square.
- **Lines are big loops.** Each line is a closed loop that takes you a decent distance,
  and to go further you change trains where two loops meet. For the endless city:
  - Loop centres sit on a jittered grid about 6 km apart (every third station square),
    each with a stable id (`Vector2i`), like the districts.
  - Each loop is a ring through the 6 to 10 stations around its centre, about 3 to 4 km
    out, taken in order round the ring: roughly 15 to 25 km of line, so a full lap is a
    long ride.
  - Neighbouring rings overlap, so they cross or touch near the border between them. The
    generator makes sure every loop shares at least one station with each of its four
    neighbours (moving the nearest station onto both rings if needed): those shared
    stations are the **interchanges**, with a platform level per line. Any trip across the
    city is a chain of loops and changes.
  - Between stations a line follows the arterial / diagonal route, smoothed into wide
    curves (a tunnel can't turn like a street); where a bend would be too tight, it cuts
    straight under the blocks instead.
  - Each loop gets a colour and a name from the seed, for the station signs and the map.
- **Entrances**: 2 to 4 per station, on the pavement or a plaza beside the main road at the
  junction: a stair (and an escalator placeholder) down under a canopy with a lit sign, the
  classic cyberpunk glow at street level. Corner lots at the junction can be reserved for
  them, like POIs.
- **Inside**: a concourse below the street, then the platforms. Placeholder kit: entrance
  stairs, concourse, platform hall (island or side platforms), tunnel straight / curve,
  crossover, interchange shaft. Tunnels carry a track bed and a walkway, so they can be
  walked or ridden by bike or hoverbike (not cars).
- **Links to the drains** (suggestion): an occasional maintenance door from a drain chamber
  into a subway tunnel, for a hidden shortcut.
- **Overrides**: `CitySubwayOverride` with the station id: move it, rename it, change its
  entrance count, or turn it off. Station names come from the seed (or the nearest
  landmark) and show on the map.
- **Trains** run round each loop in both directions on a timetable worked out from the
  clock (position = function of time and loop length), so every train is always in the
  right place without simulating it. Only trains near the player are actually built and
  moved.
- **Riding**: walk (or wheel the bike, or ride the hoverbike) onto the platform, board when
  the doors open, and ride; a simple stop display shows the next station and the
  interchanges. The train you're on is always simulated. While you ride underground, the
  city around the station ahead is generated and streamed in, so it's ready when you
  climb out. Change trains at an interchange by walking to the other platform level.
- Trains can hit you on the track (the damage model comes with traffic, M10).

## 9. Points of interest and delivery addresses

The game is pizza delivery, so the city has to give it places to start from and doors to
deliver to. The generator only makes the data and placeholders; picking orders is game
work.

- **Addresses**: every lot with a building gets a stable address, `cell + block + lot`, with
  a door position on its street (or on an alley, for the awkward deliveries) and a
  placeholder door marker. A building can have several doors (flats in a tower). A made-up
  street name per road and a house number from the seed make it readable
  ("14 Carrer Nòria").
- **Pizza shops**: a POI type, placed about one per few districts (an option), with a
  pickup spot and parking for the bike / hoverbike / car.
- Other POI types (first pass): market hall, cathedral, corporate plaza, rooftop pad,
  garage / workshop, sewer entrance, viewpoint.
- Placed by override, or by chance per district style (each style has a list), never two of
  a kind too close together.
- A POI reserves whole lots or the whole block, and can ask for a junction type next to it
  (a roundabout in front of the cathedral).
- Shown on the map with a holo marker.
- **Hook for the dawn change**: the city takes a `night` number as well as the seed, used
  only by things that should shift between nights (shop signs, closed roads, roadworks,
  a block rebuilt). Layout, roads and addresses never change with it. Not built yet.

## 10. Reuse from the other repos

- **SolarPunkGlider**: title scene, title menu, options, pause menu, loading cover, `Ui`
  theme helpers, `GameSettings` (seed, options, saving to `user://settings.cfg`), music;
  the placeholder building helpers and the `FarmProps` slot pattern; the cell override
  pattern; the `tools/` scripts for screenshots and a top-down map (`valley_map.gd` becomes
  `city_map.gd`). Its touch controls were left out; the city has its own (`touch_controls.gd`).
- **VehicleControllers**:
  - `HoverBikeController`: used as it is (brought up to the coding rules).
  - **New `CarController`, rolling ball method**: a `RigidBody3D` sphere does all the
    physics and rolls along the ground; the car model follows it, turns towards the steering
    direction and leans and pitches from the acceleration, with ray-cast wheels for looks.
    Cheap, stable on kerbs and slopes, and easy to tune. Written in the `TankController`
    style (drop-in node, model found by name, own chase camera, InputMap actions added if
    missing), as a PR to VehicleControllers, then copied in here.
  - **New `BicycleController`**, the same rolling ball method on a smaller ball, with a lean
    into turns.
  - **Walking**: a simple `CharacterBody3D` (new, `WalkController`), getting on and off
    whatever is parked nearby.
- **Coding rules**: VehicleControllers' type prefixes and an explicit type on every
  declaration: `var intHealth: int = 100`, `var fltSpeed: float = 0.0`,
  `var vc3Target: Vector3 = Vector3.ZERO`, never `:=`. SolarPunkGlider's code mostly uses
  `:=` and plain names, so anything copied from it is converted as it comes in.

## 11. Milestones

Each milestone is one or more PRs, and ends with something Jyve can run and look at.
No builds are run without Jyve's OK. City generation comes first; traffic and damage are
near the end.

| # | Milestone | Done when |
| --- | --- | --- |
| M0 | **Project skeleton**: Godot 4.8 project, folders, title / options / pause / loading cover adapted from SolarPunkGlider (desktop only), empty world with a free-fly camera, city settings resource with the master seed | Play shows the title, Start opens an empty flat ground plane |
| M1 | **Infinite explorable city (flat blockout)**: the layout data (jittered-grid Voronoi districts with ids, generated per cell on demand; styles, diagonals from avenue regions, arterials, district grids, junction merge and types, blocks, alleys, lots, addresses; both override resources); the region layer (3.7: water level, per-direction bands, city size and density falloff, random lakes, `CityWaterOverride`, presets), with cells in water skipped and the blockout showing water as a flat blue plane and bands as coloured ground; chunk streaming in rings on a worker thread and the floating origin (5); the blockout in 3D (road ribbons by class, pavements, roundabouts, block slabs by district, one box per lot from the height profile); an exploring fly camera (speed from walking pace up to ~1 km/s, scroll to change speed, climb high for an overview); a debug overlay with the true world position in cells, current district id and style, distance from start, chunks loaded and shifts so far; a teleport-to-coordinates and "jump 10 / 100 / 1000 km" key; a toggle for district borders and cell ids drawn on the ground; the map tool that draws any area to a PNG with ids, water and bands | With the Endless preset, fly in a straight line for tens of kilometres in any direction, or jump 1000 km out, and the city is still a coherent city: districts, arterials and diagonals keep joining across cell borders, nothing repeats in an obvious pattern, there are no gaps, seams or jitter, and frames stay smooth while flying fast. Flying away and back (or jumping to the same coordinates twice) gives the same city, an override changes only its own cell, and the PNG of an area matches what you fly over. With the Seattle preset, the city thins out towards each band, the coast has bays and headlands, and the lakes are long and narrow |
| M2 | **Roads in 3D**: road, pavement and kerb meshes replacing the blockout ribbons in the same chunks, junction polygons, chamfered corners, roundabouts, lane markings, signal heads, collision; shorelines: seawall, waterfront road, roads cut at the water, bridges and floating bridges | Fly kilometres out over roads with no gaps or overlaps at junctions, and along the coast and over the bridges |
| M3 | **Buildings and cables**: `CityPlaceholders` and `CityProps` replacing the blockout lot boxes, lot types by district style and height profile, window shader, door markers, cables over roads, distance LOD; the Waterfront style (piers, warehouses, port, ferry terminal) and villages past the city | The skyline reads as cyberpunk towers with a gothic quarter, at a steady frame rate |
| M4a | **Terrain: gentle hills** (PR 1 of 2, once the flat city's structure is settled): NoisyTerrain settings and cell override brought in (converted to the coding rules), `CityTerrainSettings`, `ground_height` switched from flat to the region's base height plus hills, hill and mountain values (3.7), farmland, plains, desert and mountains as playable ground, the water surface, roads, junctions, lots and buildings on slopes (3.6), far ground from the `NoiseTerrain` node, one floating origin, height shading on the map tool | The same city now rolls over gentle hills with no gaps, floating buildings or roads cutting through the ground, and the Seattle preset rolls from hilly city to foothills and mountains across the water. Jyve checks the ground before any tree is planted |
| M7 | **Sewer** (moved up, with M8, Jyve 2026-12-22): a tunnel under every arterial, diagonal and street (same floor and height, so crossings simply open into each other; 5 m trunks, 3.2 m branches), trench entrances cut into low lots (ramp down, pipe mouth, railings) with a connector tunnel to the network, water channel, lamps, collision; fly camera underground mode (U) and a headlamp. Still to come: stairs and grates on small lots, open channels, junction chambers, outfalls at the water, walking and riding the drains (M5) | Fly (U for underground) down a trench entrance, through the drains and up another |
| M8 | **Subway**: station grid and ids, loop lines and interchanges, curved tunnels, stations with entrances, concourse and platforms, trains on a clock timetable, riding and changing trains, streaming the destination, `CitySubwayOverride`, lines and stations on the map | Walk down an entrance, ride a loop, change at an interchange and come up in a district far away, already built |
| M4b | **Flora: placeholder trees** (PR 2 of 2, after Jyve has tried M4a): trees on green areas (parks, shore park band, lawns, grass courtyards), each area picking full cover, edges only, one or two trees, or none from its id and the seed; trees keep off paths, roads and car parks and stand on `ground_height`; NoisyTerrain's own trees carry on outside the city (3.6) | Parks, shore bands and lawns show the four mixes, the same on every visit, with no tree on a road, footpath or car park or floating above a slope |
| M5 | **Getting around**: rolling ball `CarController`, `BicycleController`, the hoverbike, walking, getting on and off; chase camera; keys and pad; minimap and full map | Drive, ride and walk anywhere on the roads, round roundabouts and down alleys |
| M6 | **POIs and addresses**: pizza shops, landmarks, address and door data, street names, markers on the map, a debug "pick a random address and show the route" | Pick an address and find its door from the map |
| M9 | **Atmosphere**: night lighting, fog, wet roads, neon, steam from grates, city sound; dawn light as the end-of-session look | It looks and sounds like the place at night, and dawn reads as the end |
| M10 | **Traffic and damage**: lane graph, lights from the clock, roundabout give-way, short looping cars near the player, crashes and damage | Light traffic that behaves, appearing only around you, that you can crash into |
| M11 | **Hand-off to the game**: the `night` hook, polish, performance pass, desktop export | |

**Order (Jyve, 2026-12-22):** the milestone numbers stay as they are, but the order of work is now
M0 to M3, M4a (first pass merged), **M7 sewers and M8 subway** (both underground, so they barely overlap
the highway work), then the rest of M4 (the unfinished hills items and M4b trees), then M5, M6, M9, M10, M11.
The table is in that order. The underground can also be explored with the fly camera (U lets it go below the ground).

M1 is the one to get right: everything else reads its data and streams through its chunks.
Being able to fly far out from the start shows early whether the endless city holds together
(coherent districts and roads, no visible repeats, no seams), and the PNG map still lets the
layout be tuned quickly without starting the game.

## 12. Suggestions

- **Chamfered corners for the Eixample style.** Cheap to make and instantly recognisable,
  and they give traffic and the camera room at corners.
- **Stable ids from the jittered grid**, not from Voronoi order, so overrides never break
  and the endless city is the same every time.
- **Per-system sub-seeds**, so restyling buildings doesn't move roads or sewers.
- **Lights from the clock**, so there's nothing to simulate off-screen.
- **The PNG map tool early**, to tune the layout in seconds.
- **The sewer as a bike and foot shortcut**, which gives a real reason to leave the car.
- **Awkward deliveries**: doors that face only an alley or sit up stairs reward the bike,
  hoverbike or walking over the car.
- **Later: ferries** (Jyve wants these noted): ferry lines from the waterfront terminals to
  islands and across lakes, on a clock timetable like the subway, carrying the player and a
  car or bike, so islands the bridges don't reach are still part of the city.
- **Later**: elevated roads or a monorail on pillars over the diagonals; rooftop routes for
  the hoverbike.

### M1 as built (first pass)

- Every district border is a road: an arterial for `fltArterialChance` of them, an ordinary
  two-lane street otherwise, so every block is closed and the network never has gaps. Each
  border road is drawn by one of its two cells (the lower id, unless that one isn't built).
- District streets end at the border roads in T junctions; they don't yet carry on across
  an arterial into the next district.
- Junctions are recorded as positions with a type (give way, all-way stop, lights,
  roundabout); the full node / edge graph that traffic needs comes with M2.
- Roads stop at the water for now; bridges come with M2 (done, see M2 as built).
- Region heights (hills, mountains, the base height) are stored in the presets for M4 but
  not used yet.

### M2 as built (first pass)

Written, not yet run (Jyve runs it first).

- **One road sheet per district.** The carriageway is a single flat sheet over the district's
  land (the whole outline, or the traced land on the shore). Blocks are raised pavement slabs
  with 15 cm kerbs on top of it, so junctions of any shape, chamfered corners and the
  waterfront road are simply the road left between blocks. Neighbouring outlines meet
  exactly, so there are no gaps or overlaps at borders or junctions. Block corners are rounded
  (2.5 m kerb radius) and alleys split their block's slab, down at road level.
- **Border roads where the other district has no city**: the drawing cell paves the far half
  too.
- **Junctions known across borders.** Corner junctions and avenue-border crossings are now
  decided from the cell ids alone (this moved a few M1 roundabouts), and each cell asks its
  neighbours' grids where their streets end on the borders it draws. So every block that a
  roundabout ring reaches is cut clear of it, and every border road's markings break, with stop
  lines and signals, where any street meets it from either side.
- **Markings** (traffic on the right, as in Seattle): streets have a dashed centre line;
  arterials double yellow, lane lines and edge lines; diagonal avenues a raised planted
  median with lane and edge lines (double yellow on their bridges). Markings break at every
  crossing. Approaches get a stop line and zebra crossing at lights and all-way stops, and a
  dashed give-way line where the narrower road gives way and at roundabout entries.
  Roundabouts have a grass island and a dashed lane ring.
- **Signals**: a pole on the right-hand kerb at each lights approach, an arm over the lanes and
  a three-lamp head facing the traffic. Which lamp is lit is fixed for now; M10 runs them from
  the clock.
- **Shore.** Shore districts trace the coast on a 24 m grid, split 4 x 4 where the shore
  crosses (marching squares, edges found to about 40 cm). Blocks keep `fltWaterfrontWidth`
  (18 m) back from the water; the strip left is the waterfront road with a dashed centre line,
  then a 4 m promenade and a stone parapet on a seawall that drops into the water. The parapet
  opens where bridges land; streets that reach the water end at the parapet.
- **Bridges.** Roads are tested for water every 10 m along their whole line (the same spots
  from every cell). Arterials and diagonal avenues bridge a crossing up to the region's
  `fltBridgeMaxSpan` if both ends land in the city; streets stop at the water. Crossings of a
  lake longer than `fltFloatingBridgeMin` (250 m) are floating bridges, flat on pontoons like
  I-90; the rest are arched (rising at most `fltBridgeRise`, under 5%) on piers every 40 m,
  with railings. Bridges over cells with no city are still drawn.
- **Collision**: one concave shape per cell (road sheet, kerbs, islands, medians, seawall,
  parapet, bridges, signal poles), made one cell a frame for cells within
  `fltCollisionRadius` (900 m). The M0 ground's flat collision plane is still there under it;
  falling into the water waits for M5.
- **Look**: a wet road shader (puddles that are nearly mirror-smooth, repeating every 400 m so
  the floating origin never moves them); markings glow a little so they read at night.
  Puddles never form on grass (verges, parks, islands), and "Puddles on the roads" on the
  options card turns them off (Jyve, 2026-12-19).
- **After the first run (Jyve, 2026-12-19)**: where roads run alongside each other or merge
  at a shallow angle (under 30 degrees), only the bigger road (avenue, then arterial, then
  street) is painted there and the smaller one gives way as it joins; every cell also knows
  the nearby avenues' whole lines, so a border road beside an avenue in the next district
  stops its markings too. A stretch under 15 m between two junctions counts as part of the
  junction (nothing painted, so lines and zebras don't double up); zebras need 25 m. No signal
  pole stands where another road is. Slivers between roads too small for a block are kerbed
  traffic islands instead of open road. `CitySettings.bolDriveOnLeft` mirrors lanes, stop
  lines and signals for a city that drives on the left.
- **Water edge, after the second run (Jyve, 2026-12-19)**: no road follows the coast any
  more. Along every shore runs a park band (`fltShoreParkWidth`, 10 m of grass) with a 3 m
  footpath and parapet on the seawall; streets that reach the water stop there as dead ends,
  and only bridges carry on across (the band opens 22 m either side of a bridge end). Blocks
  are clipped back from the most landward water along their edge, so no block slab sits in
  the sea. A lot partly in the water becomes parking if a road reaches it, else a small
  park, and only its dry part is drawn; a lot whose middle is wet is dropped. The ground
  squares on a cell's outline are clipped to it, so unbuilt cells meet built ones without
  the triangular gaps that showed the old grid plane underneath.
- **Water edge, after the third run (Jyve, 2026-12-19)**: the park band is no longer built
  from small squares (which gave stepped, jagged edges against the roads). It is a strip
  along each shoreline segment plus a disc at each joint, clipped to the land, so its inland
  edge is a smooth curve; it also picks up the shoreline just past the district's outline so
  it runs on into the next district. Shore districts are now grass, paved only where the
  roads (border roads their own half), junctions and car parks are, so leftovers by the
  water are lawn instead of ragged asphalt. Roads are tested along both edges every 5 m:
  where an edge comes within a metre of the water the road is left out (it runs along the
  coast), and its ends there are pulled back by the park's width; an end cut by the water
  is pulled back until both edges, and the park's width beyond, are dry. A road cut off at
  both ends and under 60 m long (a small island) isn't paved at all, and junctions left
  with under two arms go. Where a block is cut back from the water, the part cut off is a
  car park (asphalt on the land, a row of bays along the cut). Not done: straight quays for
  mooring; the coast still follows the region's water shape, and smoothing the band was
  enough for the jagged edges. Straight quays could come later as a value on the region.
- **Not yet**: no lane arrows or street name signs; medians stay closed where a border road's
  other side isn't known (border arterials have painted double yellow, not medians).

### M3 as built (first pass)

Written, not yet run (Jyve runs it first).

- **City buildings stay the blockout** (Jyve, 2026-12-19): one prism per lot from the height
  profile, coloured by type, as before. SolarPunkGlider's placeholder buildings are used
  for the villages only. So `CityProps` slots for the city were not made; the rural
  placeholders each carry a ModelOverride id instead (`village/cottage`, `village/farmhouse`,
  `village/barn`, `village/shed`, `village/silo`, `village/chapel`) for swapping in real
  models later with [ModelOverride](https://github.com/JyveAFK/ModelOverride).
- **Windows** (`building.gdshaderinc`): drawn on the walls, in a style per lot type: office grids
  on mid-rises, glass curtain walls with offices lit in runs on towers, tall pointed windows
  on gothic houses (now and then lit like stained glass), shop windows on the ground floor of
  shops, one high strip on warehouses. Each building has its own seed, so its lit windows
  differ from its neighbour's; most light is warm or office white, a little is neon. The
  windows are laid out in the wall's own metres (stretched so whole columns fit between its
  corners), not world positions, so nothing moves when the floating origin shifts. Daylight
  still turns their glow off.
- **Details** (drawn to 700 m): a lit door at every address (a wider one on towers), glowing
  rune frames on some gothic doors by the district's `fltFantasyAmount`; awnings and neon
  signs (flat or blade) on shops, some in the runes' colours for talisman and herbalist
  shops; plant rooms and antennas with red beacons on towers; plant boxes and water tanks
  on other roofs; small spires on some gothic houses and a tall one on gothic landmarks.
- **Cables** (drawn to 1.1 km): strung across a road between two buildings that face each
  other, below the lower roof, from 15 m (8 m in the gothic quarter, 6 m over alleys) up to
  60 m, sagging, one to three at a spot, a few hung with lanterns (more where the fantasy
  amount is high). Every 9 m over alleys, 12 m on gothic streets, 20 to 60 m on other
  streets by style, every 70 m on arterials, none over diagonal avenues. Not yet over border
  roads, as a cell only knows its own side's buildings.
- **Waterfront and port** (`CityPort`): along a shore district's coastline, piers every
  85 m or so in Waterfront districts (150 m in the corporate core), kept only if the whole
  deck is over water and clear of bridges and other piers: plain timber piers on piles with
  bollards and lamps, container quays (Waterfront only) with one or two gantry cranes along
  a side (a crane is left out where it, boom included, would come within 8 m of another
  pier's cranes or reach past the district) and stacks of containers, and one ferry terminal in about half of the districts
  (a glass hall and a gangway, unused until ferries). Decks are level with the shore park
  and walkable (in the cell's collision); the parapet opens where a pier starts. A quarter
  of the Waterfront's warehouse lots are now open container yards. Straight mooring quays
  are still not done.
- **Villages** (`CityVillages`): out in the farmland and plains bands, on a jittered grid
  `fltVillageSpacing` apart (most squares get one): a crossroads of lanes with cottages along
  them, a chapel on a corner and a farmstead or two out along the main lane. Lone farmsteads
  (a farmhouse, a barn, maybe a silo and a shed round a yard) are scattered over the farmland
  650 m apart. Each cell places the buildings whose middle is in it, so villages carry on
  across cells. The roads between them, and the fields: "Farmland".
  The Endless preset has no bands, so no villages.
- **Distance**: details stop at 700 m, cables at 1.1 km, low buildings at 1.8 km, village
  buildings at 3.5 km; towers and cranes are drawn to the horizon.
- The PNG map tool also draws piers (ferry terminals in cyan), village lanes and rural
  buildings.

### Highways and walls (as built)

Jyve 2026-12-22: huge smoothed loops that roughly follow the district borders and split the
city up, about 6 miles (9.7 km) across, with an occasional route through downtown. Highways and giant
walls (below) are two settings since 2026-12-30, and a city can have either, both or neither: highways
are on by default, walls off (Jyve). A car must be able to drive all of it: on, along, between highways, and off.
Over water a highway is a bridge.

- **Network** (`CityHighways`): regions on a honeycomb `fltLoopSize` apart, each site moved a
  little, so the corners where three meet are miles apart and near 120 degrees. A district
  belongs to the nearest site; a border between two regions is on a route. A dense region may be
  cut in two by one downtown route (`bolDowntownRoutes`, `fltDowntownDensity`; one region in
  three at most, so two never end at one spot).
- **Route**: the whole chain of borders between two corners, walked end to end, smoothed as one
  curve (no bend under 280 m radius) and made once, so districts can't disagree. Height, ramps
  and crossings are functions of the distance along it. Heights: slow noise from about at grade
  to `fltHighwayRaise`, up over water and downtown, up at crossings, never steeper than about 4.5%
  outside the mountains.
- **Interchange**, where three routes meet (rare, takes a lot of land): each carriageway splits
  450 m from the corner into a two-lane inner link and a one-lane outer link, and each link is a
  one-way curve that merges into the highway it goes to. Arriving carriageways climb 7 m first and
  links come down along their way, so links that cross pass over each other. No barrier or lamp
  where two links split or join: the wedge between them is road until it is 2 m wide, then a solid
  block with a rounded nose fills the space between the two parapets until it is 4.5 m wide.
- **Mountains** (Jyve 2026-12-23: keep the highways there, no cuttings or tunnels, a bit steeper,
  round the side of a mountain where they can): the grade may go up to `fltMountainGrade` (12%;
  lower is gentler but stands on taller pillars), only as steep as the ground asks. A route may
  leave the borders by up to 900 m to keep to a mountain's side (`_contour`, the cheapest way over a
  grid of spots, where steep ground costs more).
- **Heights always meet**: an interchange is high enough for its links to clear the ground, for each
  of its routes to clear the ground beyond without climbing too steeply, and, in the mountains, for
  each route to reach its other end (`interchange_height`). So a deck is never under the ground.
- **Ramps**: a set per `fltJunctionMinDistance` (5 km; 0 turns them off), on dry built-up land. An
  added lane leaves the hard shoulder through a gap in the parapet and comes down beside the deck
  to a cross street with lights; one off and one on each way. `bolRamps` (on by default) turns every
  ramp on the map off, islands too; the highways still join each other.
- **Island ramps** (Jyve 2026-12-22): where a route crosses land under 9 square km with water all
  round (`CityHighways._island_at`, a flood fill on a 50 m grid of the water map), it gets its own set,
  whatever `fltJunctionMinDistance` says. Only the cross street and the ramps' feet need dry land; the
  rest stands in the water. A route that only clips the island bends up to 150 m to pass over enough
  land, and ramps close to an interchange are shorter (down to 70%). None on islands with no city, or
  within 800 m of an interchange. The shore's park band stops at the frontage roads and its parapet
  opens under the ramps' feet.
- **Streets** (`CityHighwayStreets`): frontage roads are ordinary street-level roads each side of a
  highway and round its interchanges. Streets that reach the highway end there in a junction (lights
  for arterials and avenues), with no kerb across. Roads cross underneath only every
  `fltCrossingSpacing` or so, square to the highway, with lights at both frontage roads.
- **Meshing** (`CityHighwayMesh`, "highway" surface): each district draws the stretches whose middle
  is in it. Pillars keep off crossing roads and lower links.
- **Check** (`tools/check_highways.gd`): builds the real cells near a spot, drives a car's shape along
  every link, ramp, frontage road, crossing and street mouth there, and reports anything in the way.
- The PNG map tool draws main routes green, downtown routes cyan, links orange, ramps white and
  crossings yellow. Title, New game, More: "Highways" Off / On (`GameSettings.bolHighways`).
- **Open**: highways over open sea run on endless pillars; in the mountains some pillars are over
  200 m tall; mountain lakes aren't treated as water yet; street
  bridges over water aren't checked against a highway crossing the same water; crossings aren't yet
  lined up with the arterials either side; on hilly islands a ramp can be about 9% steep or have a
  kerb-high bump at its foot, and a street may meet a frontage road over the shore park's kerb.

### Giant walls, gates and the sea wall (as built)

`CitySettings.bolWalls` (title, New game, More: "Giant walls" Off / On; off by default). Honeycomb loops
like the highways', as walls 60 to 100 m tall and 30 m thick ("Giant walls" group in the city settings).

- **Two networks**: `CityLayout.objHighways` and `CityLayout.objWalls` are two `CityHighways`, the second made
  for walls. The walls' loops lie half a loop to the side of the highways' and have their own seed, so the
  two only cross. Ask `routes_near`, `routes_in` or `on_route` of `CityLayout` for both. Whether a city has
  walls is `objWalls.walled()`, and a mission that needs them asks that (`MissionRunner.is_wanted`).
- **Extra-wide gates** (`Route.arrPasses`): where a highway goes through a wall, on its raised deck. The opening is
  as wide as the deck and lit, with no door and no guards, and the walls' side roads run underneath. The wall
  bends to be crossed squarely (`_square_up`); gates, drains, ramps and stations keep clear of the spot.
  Where it can't be done (an interchange, a ramp or a slanting crossing too near), the wall stops in a round
  tower each side of the highway, and its side road runs round the tower's foot. That is mostly on the Miami
  map, whose highway loops are small.
- **Cities from before**: a saved game from when it was one choice keeps its city, stone for stone. "Walls"
  then meant walls on the highways' loops and downtown highways that end at a gate, which is `bolOldWalls`:
  saved games carry it, a new game never has it. "Downtown highways" below is about those cities only.

- **Routes**: a wall is a `CityHighways.Route` with `bolWall`. It is smoothed far less than a highway
  (bends down to about 110 m), so it keeps to the district borders. It runs from corner to corner past
  the ends of downtown routes; three walls meet in a round tower (an `Interchange` with `bolWall`). Its
  height is slow noise over evened-out ground (`wall_height`, `wall_base`), so walls meet level.
- **Water**: it stands on dry land only (`pckStands`), not on islands under 9 sq km, and ends in a
  tower at the water's edge. It carries straight on over water under about 50 m wide, and leaves a gap
  where a street bridge's deck passes its end.
- **Gates**: about every `fltGateSpacing` (1,200 m; 0 for none), each where a district border's
  arterial meets the wall, plus one at the end of every downtown highway. A street runs through a
  16 m wide, 9.5 m high opening, with lights at the side roads. Only where there is city both sides.
- **Side roads**: one along each side, as the highways' frontage roads (`CityHighwayStreets`); all
  other streets end there in junctions.
- **Under it**: drains pass beneath about every 380 m (`arrDrains`, read by `CitySewer`), and the subway
  runs under as it does everywhere.
- **Downtown highways**: the route turns to meet its gate squarely. The deck comes down to the ground
  160 m short of the wall, at a cross street with lights that joins both frontage roads; an avenue
  carries on through the gate. Where the water is in the way, the highway ends the same way at the
  nearest dry, fairly level place inland, with no avenue.
- **Sea wall** (`bolSeaWall`, off; `CitySeaWall`): a wall as big as the others in the water 14 to 44 m off
  the coast: the band between two contours of a blurred map of the sea on a 20 m grid. Lakes and islands
  under 9 sq km are left out. It opens under itself for bridges, and there are no piers behind it.
- **Check**: `tools/check_highways.gd --walls` (and `--sea`) also drives the highways through the extra-wide gates,
  the gates and the corners' side roads; `--old-walls` a city from before, with the downtown highways' ends.
  `--no-highways` leaves the highways out. `tools/city_map.gd --walls` draws walls dark red, gates yellow, extra-wide
  gates magenta.
  It also rides a bike's shape up every ramp and along the top, and through the corner towers.
- **Doors** (Jyve's go 2026-12-30; `WallGates`): one leaf for each way, which goes up. The gate belongs to the
  faction of the area it stands in (`Gate.intFaction`), and it depends on how they like you:

  | They | The sign says | What happens |
  | --- | --- | --- |
  | like you (10 or more) | DRIVE UP | the door goes up as you come |
  | don't mind you | STOP AND WAIT | stop at it, 4 seconds (`fltGateWait`) |
  | don't like you (-10 or less) | STOP: TOLL 15 | stop at it, 10 seconds (`fltGateLong`) and 15 credits (`intGateToll`), or what you have |
  | hate you (-30 or less) | KEEP OUT | it stays shut for everybody while you are within 45 m |

  The numbers are in `faction_settings.tres`. While you run the guards' own job every door they keep opens. A door never
  comes down on you. The city's traffic asks for the door as it comes (`TrafficDriver._for_gate`), and you can slip
  through behind it. The next gate along often belongs to somebody else.
- **Guards**: four at the door and up to four along the top, in the faction's cloth, with a halberd. For looks: nobody
  fights. Swap them with your own model: `people/wall_guard`.
- **The way up**: the tower beside each gate is hollow. A lit doorway ("WAY UP") in the gate's passage leads to a
  spiral ramp, 5 m wide and 18% steep, five to seven turns, which comes out on top. Room for a bicycle, a motorbike, the
  hoverbike or a car. F over a wall lands you on its top.
- **Along the top**: the round towers at corners and ends are open halls now, with an archway for each wall and
  look-outs, so you can ride from gate to gate all the way round.
- **The night watch's supper** (`wall_guards.tres`): a rare job by phone, only in a city with walls and never from a
  faction that dislikes you. One pizza for the guard at the door, then three along the top; they lend a hoverbike.
  The mission editor has them as a place: "the guards of a gate in a giant wall", with "Gate up to".
- **Finding one**: gates are on the maps by name and in the debug "Find nearest".
- **Open**: steep side roads on steep shore hills; with both on, a city takes about a third longer to build. Gates out in the farmland: "Farmland".

### M7 sewers (as built, first pass)

Written by `CitySewer` (plan, plain data, made at the end of `make_cell`; `CityCellData.objSewer`) and
`CitySewerMesh` (meshes, new "sewer" surface). All numbers are constants at the top of `city_sewer.gd`.

- **Network**: every arterial, diagonal and street has a tunnel along its centreline (alleys none).
  Every tunnel has the same floor (8.5 m under the ground) and height (4 m), so where two cross, or
  one ends in another, the walls inside the other are simply left out and they open into each other
  (`CitySewer._find_openings`, exact per wall). Trunks (big roads) are 5 m wide, branches 3.2 m.
  The tunnels under the neighbours' border roads and street stubs are known too (not drawn) so the
  ends line up across district borders. Shore districts have tunnels too (no trench entrances); cells
  with no city have none.
- **Where tunnels end on each other** (gap fixes, Jyve 2026-12-22): the road network is made of
  pieces, so tunnel ends meet at bends, Y junctions and district corners. Ends within 1.5 m are one
  node (`CitySewer._make_hubs`): two tunnels of one width going straight on just lose their end
  walls; anything else gets a round hub chamber (4.5 m radius, `CitySewer.Hub`, meshed by
  `CitySewerMesh._hub`) with a mouth as wide as each tunnel, each tunnel trimmed back to its mouth.
  A district corner is always a hub, with a mouth for the third border (between the two neighbours)
  worked out from their sites, because no district sees all three; the lowest-numbered built
  district draws it. Tunnels reaching a border with nothing to meet (a diagonal crossing) are left
  open. Where one tunnel crosses another the walls overlap slightly (no slits). In shore districts
  the neighbours' tunnels only count where there is no water 20 m either side.
  Two tunnels of one width that meet at a slight bend (up to about 11 degrees) are mitred: each
  wall's end corner stands on the plane that bisects the bend (`CitySewer._mitre`, stored as
  `Tube.fltMitre*`), so both pieces share the same corner posts and nothing is open on the outer
  side. Mitres are worked out after every end has moved, since moving a far end turns a tunnel.
  Tunnels left open at a district border carry on 4 cm past it (`FLT_BORDER_OVERLAP`), because the
  two districts cut the border a few mm apart.
  A neighbour's street stub reaches 1 m past the border (for the road surface) while its tunnel ends
  on the border, so the stub's tunnel is cut back by that metre (`FLT_STUB_OVERSHOOT`); walls only
  open into tunnels that are really there (stubs, dry stretches, drawn tunnels), never into one
  dropped for being too short between two hubs.
  Known limits: tunnels under ~6 m between two close hubs are dropped (the two hub chambers
  overlap there); hub floors have no water channel.
- **Trench entrances** (Jyve's photo): a low lot with a sewer candidate, at least 45 m from every
  arterial or diagonal tunnel (so the subway's station junctions stay clear) and 5 m outside the
  highways' corridors (`arrCorridors`, out to the frontage roads' kerbs),
  at most one a block and about half of the candidates. A trench 9 m wide and 24 to 40 m long runs
  along the lot's longest edge, sunk 8.5 m: a ramp down at one end (1 in 2, orange chevrons), railings
  round the top, the pipe mouth (3.2 by 4 m, dark frame, warning lamp) in the other end wall, a water
  strip down the floor. A connector tunnel runs straight on from the mouth to the first tunnel it meets
  (at most 70 m, or the lot gets no trench). The road sheet and the block slabs get a hole there
  (`CitySewer.carve`, convex pieces); the lot's building and slab are dropped (`Lot.bolTrench`).
- **Look**: concrete walls, a water channel and a lamp every 24 m (glowing vertex colour). The
  "sewer" surface is on render layer 2, which the Sun's cull mask leaves out, so daylight does not
  shine through the ground; a camera lamp (`World`) comes on below the ground.
- **Exploring**: U toggles underground mode on the fly camera (it then has no ground floor).
- **Options**: title row "Sewers" On/Off, off by default (`GameSettings.bolSewers`,
  `CitySettings.bolSewers`). Off, no cell plans any drains: lots that would have had a trench keep
  their low building (which can then be picked as the district's pizza shop), and no other lot or
  road changes.
- **Depths shared with the subway** (agreed with that thread): everything sewer is within 8.5 m of
  the surface, but for the cisterns (14.5 m, kept clear of the subway's stairs); subway concourse ceiling 17 m, tunnel crowns 22 m or deeper. The subway's entrance
  stairs (6 by 12 m shafts beside the road) are the only things that pass the sewer level.
- **Storm drains, second pass** (written 2026-12-29, tested in Godot in the cloud 2026-12-30):
  - *Arched roofs*: up from 2.2 m on the walls to 4 m in the middle (`CitySewer.vault_y`), six flat strips. Every tunnel's
    arch starts and ends at the same heights, so where two cross their roofs meet along straight diagonals. The chambers
    have domes 1.5 m higher, and water across their floors.
  - *Manholes*: a shaft and ladder about every 100 m under every street, clear of junctions, with the cover in the road
    above it (`street/manhole`). On foot, E climbs down or up. With the drains on there are no other covers. The climb goes
    through the road; there is no real hole, so nothing can fall in. The view is from inside the shaft (Jyve, 2026-12-30):
    over your head looking down on the way down, under your feet looking up on the way up, and behind you again once your
    head is over the street (`CityPlayer._follow_ladder`, the `FLT_LADDER_*` numbers). Behind you there is only earth.
  - *Cisterns*: under every park with room for one (28 by 16 m at least, 60 by 36 m at most), not by the shore. A hall
    on columns, floor 14.5 m down, with ledges where the tunnels come in and ramps down (1 in 2).
  - *Floods*: in a flash flood the cisterns under that district fill to 5.2 m in 75 s, and empty in 3 minutes after it
    (`CityCisterns`). You swim, the hoverbike floats. The tunnels stay as they are, and the street's flood does not
    get any lower for it.
  - *See-through tunnels* (Alan saw it in game, 2026-12-29; fixed, not run yet): the drains faded with the distance from their district's
    middle, sooner still on light quality, so at a district's corners they went see-through round you. They are now
    drawn whole to 250 m past the district (`CityChunk.FLT_SEWER_VIEW`), on every quality.
  - *Web*: all made in code in the "sewer" surface, no new shader or picture. About three times the triangles the drains
    had (12,000 against 3,600 in a 300 m test district), only with Sewers on.
- **Left open**: water rising in the tunnels in a flood, stairs and grates on small lots, open concrete channels between districts,
  outfalls to the water (shore districts have no drains), the `sewer_access` "no tunnels
  here" override beyond the existing block one, drains on the PNG map, walking and riding (M5), and a
  check of trenches against the subway's `entrance_shafts` once that exists.

## 13. Open questions

None at the moment.

### M5 getting around (as built, first pass)

Written in `game/player/` and `game/ui/city_map_view.gd`. Not yet run in Godot when written.

- **Flying stays the start.** The world opens with the fly camera as before; F goes down to the nearest road
  (or, below the ground, to the floor under the camera) on foot, with no vehicle there until the phone
  brings one (Jyve, 2026-12-27). Over a highway's deck, ramp or link it goes down onto that instead, in a lane, facing the way it runs
  (`CityHighways.road_below`); Backspace on a highway does the same. With no road near (the mountains) it is the
  last safe spot if that is close by, or else the ground right there. F again flies off. The fly camera is also the chase camera, so streaming, the floating origin, trains
  and the compass follow it without knowing about the player.
- **Car**: VehicleControllers' `CarController`. **Bicycle**: the same class with a 0.45 m ball, about
  29 km/h (43 sprinting) and a deep lean. **Hoverbike**: VehicleControllers' script in the coding rules, with a
  spring that follows slopes (so it can float at 1.1 m and fit the drains), water as a surface, brakes, and
  the bank on the model only. Space is set by `fltAllowThrust` in `handling/hoverbike.tres` (Jyve 2026-12-27): -1
  nothing, 0 a jump, above 0 the seconds the thruster can be held (100 for now, to reach the skyscraper roofs),
  full again in 3 seconds (`fltThrustRefill`), but only once landed on a street, a roof or water, so nobody flies for good. Walls: see "Hitting walls". **Walking**: a capsule with step-up for kerbs.
- **Solid city**: buildings, container stacks, cranes, village buildings, trench railings and the ground of
  districts with no city are now in the collision (trees are not). The flat plane at height 0 is no longer
  solid in the world, as it would have cut through the drains. The physics engine is Jolt, as in VehicleControllers.
- **No cars in the drains**: three posts across each trench's ramp (2.25 m gaps; the car's ball is 3 m) and
  solid railings. A car that gets below the ground anyway is put back on the road.
- **Water** (swimming and the jetski, Jyve 2026-12-27; tested in Godot in the cloud): the hoverbike crosses it.
  The car and bicycle sink for a moment and are put back on the nearest road. On foot you swim (Shift: faster),
  mountain lakes included. F over open water starts you swimming, with no jetski waiting (Jyve); the phone brings the jetski to
  a swimmer, E gets on and off. Backspace with no road near leaves you swimming there.
- **Out of the water**: walk up a beach, or swim against an edge up to 1.95 m over the water
  (`WalkController.fltClimbReach`): piers, quays, low country banks, and where the parapet opens for a bridge.
  The city's parapet (2.6 m over the water) and the giant sea wall are barriers, with no ladders (Jyve).
- **Hitting walls** (Jyve 2026-12-27; tested in Godot in the cloud): every vehicle can back off a wall at once. How
  much speed a hit costs: "How hard a hit is". The car and bicycle's ball would also grip the wall with its spin and roll
  up it: `CarController._stop_wall_climb`.
- **How hard a hit is** (Jyve 2026-12-28; tested in Godot in the cloud; `game/player/hits/`): a `HitFeel` file holds two graphs,
  multiplied: the angle to the wall (0 sliding along it, 90 straight into it) and the speed. The result, the hardness from
  0 to 1, sets the damage, what the pizzas lose, how long the engine is out and how much the view shakes. The speed lost
  follows the angle graph. Under 30 degrees you slide on with nearly all of it and the nose swings along the wall
  (`fltSwing`), unless you steer into it; only near head-on stops you. `WallTouch` makes one long scrape one hit.
- **Crashes option** (same go): Forgiving (the default), Normal or Tough, one file each (`forgiving.tres`, `normal.tres`,
  `tough.tres`). To add one, duplicate a file, name it and add it to `hit_feels.tres`; the options card lists it by itself.
  Forgiving starts to do damage at about 45 km/h and stalls the engine for half a second at most.
- **Steering keys** (Jyve 2026-12-28; tested in Godot in the cloud; `SteerRamp`): a tap steers a little, holding builds up to the full
  turn, letting go straightens quickly. Per vehicle, in "Steering keys" of its handling file: `fltSteerTap` (what a tap gives,
  0.2 of a full turn), `fltSteerBuild` (0.5 s to the full turn), `fltSteerBack` (0.08 s back). Sticks, pad and touch, steer
  directly. The option "Steering (keys)", Gentle, Normal or Quick, scales the first two (`GameSettings.steer_tap`, `steer_time`).
- **Kerbs** (Jyve 2026-12-27; tested in Godot in the cloud): to the car's ball a kerb's edge is a steep little ramp, which
  threw it up to 3.6 m high at 100 km/h. `CarController._stop_kerb_hop` lets it rise only to the kerb's top (steps up to
  `fltKerbHeight`, 0.35 m). Ramps still throw it. On foot, `WalkController._step_up` carries you over a kerb or stairs
  without losing speed, and the model and camera ease over the edge.
- **Not through the world** (Jyve 2026-12-27; tested in Godot in the cloud): open water has no solid bed, so a
  falling hoverbike is stopped at the surface however fast it comes down. Anyone below the ground or the
  water with nothing solid under them is put back within about a quarter of a second (`CityPlayer._catch_fall`): the
  hoverbike up onto the water if that is above it, otherwise onto the nearest road.
- **Ways out along the waterfront** (`CityShoreWays`, Jyve 2026-12-27; tested in Godot in the cloud): each 100 m of
  a built district's shoreline (`fltShoreWayEvery`) has a 30% chance (`fltShoreWays`) of an opening in the parapet:
  a boat ramp, stairs into the water or a sloped beach, each rolled equally. A boat ramp needs clear ground behind it to a
  road or car park, and is paved up to it; where the rolled kind doesn't fit the others are tried. That comes to
  about one every 330 m. They keep clear of bridges, piers, highways and stair holes, have a lamp each side, and
  show on the maps. The jetski runs up them and can back off; a car can drive down a ramp and up again.
  Where the giant sea wall stands there are none on the sea; lakes keep theirs.
- **Jetski**: about 94 km/h, 136 with Shift. Only on water; it grounds on a beach and can back off. The wake is
  a mesh made from where it went, moved with the floating origin.
- **Microlight** (Jyve 2026-12-27; tested in Godot in the cloud): VehicleControllers' microlight, flying by the same
  numbers except the engine's climb (6 m/s instead of 2.5, so it clears the towers: about 4.5 m/s net). Shift runs the engine and
  takes off in about 13 m; S nose up (brakes on the ground, then backs up), W nose down, A / D bank. 5 minutes of
  fuel, refilled in 10 seconds standing on the ground. The phone brings it to a spot with room for its 10 m wings and
  30 m of clear way ahead: by you, or on the nearest road. It lands on streets and roofs, turns away along walls it
  runs into, and in the water it is lost and put back on the nearest road. No damage yet (M10), no wind or thermals.
- **Setting up the handling** (Jyve 2026-12-27; tested in Godot in the cloud): each vehicle has a file in
  `game/player/handling/`, read by the game and by `game/player/test/vehicle_test.tscn`. Open that scene, click
  its top node, run it with F6, change a value and save: the running scene reads the file again at once. The same goes for
  the crash files. Top right it shows the last hit: angle, speed before and after, hardness and what it did. Keys 6 and 7
  go through the Crashes and Steering options there.
- **Streaming**: a body is held still, keeping its speed, while the district under it has no collision yet.
- **Subway**: R boards on foot or with the bicycle or hoverbike.
- **Maps**: a minimap (bottom right, turns with the camera; the phone hides it) and a full map (M; drag, wheel, pad)
  from the same layouts as the city. Stations are white, drain entrances orange, your vehicles blue. The full
  map lays out districts past the built ring on worker threads.
- **Not yet**: street names and addresses on the map (M6), sounds for the vehicles, collision for trees,
  traffic and damage (M10).

### Phone, waypoint and view lock (as built)

Jyve, 2026-12-27; tested in Godot in the cloud. In `game/ui/phone/`, `city_waypoint.gd` and `city_player.gd`.

- **Phone**: Tab (D-pad up) holds it up on the right; Tab or Esc puts it away. The game runs on and the keys still
  drive; only the mouse is the phone's. Flying, you look round with the right mouse button. Each screen is a `PhoneApp`.
- **Orders app**: see "Deliveries (as built, first version)".
- **Map app**: the city's own map, with you kept in the middle until you drag it. Click a delivery's number or
  any spot to set the waypoint; click its pin to clear it. The full map (M) takes clicks too. There is no route
  to a waypoint over 4 km off until you get nearer, only its pin. The button at the top shows or hides the
  minimap, and is remembered.
- **Factions app**, and paying at a garage in the Vehicles app: see "Crashes, garages and factions (as built)".
- **Vehicles app**: a button each, greyed out with the reason if one can't come ("Needs water", "Slow down
  first", "No room here"). This is the only way they come. One stays where you leave it;
  a teleport puts away all but the one you are on.
- **Pad**: the D-pad steps through the phone's buttons, X presses, Start puts it away. It can't click a spot on
  the map; "Next delivery" steps through the deliveries instead.
- **View**: in a vehicle, what you look round turns with the vehicle, holds for 1.5 seconds and drifts back over
  about 4 (`FLT_LOOK_HOLD`, `FLT_DRIFT`, `FLT_DRIFT_MAX` in `city_player.gd`). V (R3) locks it where it is; you can
  still move it with the mouse. V again, or getting off, lets it go.

### M6 points of interest (as built)

Built as separate PRs in this order (Jyve, 2026-12-24): addresses, single landmark buildings,
airports, service stations and single-lane mountain roads, then whole landmark districts.

**Addresses** (`city_addresses.gd`; not run in Godot when written):

- Worked out last in `make_cell`, after the highways, shore, subway and drains have changed the streets,
  so a door is always on a road that is there. Border roads drawn by the next district count too.
- A building's id is district, block, piece and lot, and stays the same for a seed. House numbers are odd
  on one side and even on the other, and narrow lots share one with a letter (14, 14b). Buildings in the
  middle of a deep block have an address but no street in front (`Lot.bolOnStreet`).
- **Pizza shops**: one in every 3 by 3 districts (`CitySettings.intPizzaSpacing`), a shop or a low
  building's ground floor, with an awning and a glowing slice over the door.
- **Maps**: pizza shops on both, street names on the full map once zoomed in.
- **Waypoint and route** (`city_waypoint.gd`, `city_route.gd`): a beam at the door and the way there on the maps. So that it
  isn't lost among the neon (Jyve, 2026-12-28) bands wind down it, it swells and shrinks, an arrowhead turns over the door, both have dark
  edges, and it grows with distance (`waypoint_beam.gdshader`; one mesh, one material). The test
  deliveries that were here are real ones now: see "Deliveries".
- **Open**: parking at pizza shops, several doors to a tower, one-way streets in routes.

**Single landmark buildings** (`city_landmarks.gd`, `city_landmark_mesh.gd`; not run in Godot when written):

- About one district in six has a landmark (`CitySettings.fltLandmarkCells`), and about a third of those a
  second, different one (`fltSecondLandmark`). The kinds belong to the district's style:

  | Style | Landmarks |
  | --- | --- |
  | Corporate core | green spire tower, twin towers with a lit skybridge |
  | Eixample grid | mosaic corner house, iron and glass market hall |
  | Gothic quarter | black and gold tower, striped arch front, brick corner house with a turret |
  | Mixed fringe | neon cinema, capsule tower |
  | Open / plaza | glasshouse, observation tower |
  | Waterfront | lighthouse (as near the water as it fits), liner hotel |
  | Industrial | gasholders, four-chimney power station |

- Each takes a rectangle at the edge of one block facing its street; lots under it go and lots it clips are
  trimmed. It only goes where lots already stand, so never on a highway strip, subway entrance or alley. If
  a kind doesn't fit anywhere in the district, another of the style's kinds is tried, then it is left out.
- Which districts are meant to have which comes from the ids alone (`CityLandmarks.kinds_of`), so the map can
  be searched without laying districts out.
- A gold diamond on both maps, with the name on the full map once zoomed in. They have addresses, but are
  never the pizza shop.

**Airports and skyports** (`city_airports.gd`, `city_airport_mesh.gd`, `city_finder.gd`; not run in Godot when written):

- **How many**: the map is cut into squares of about 1,000 districts with at most one airport each
  (`CitySettings.intAirportCells`), and squares of about 200 with at most one skyport (`intSkyportCells`). Some
  squares have no place that fits, so there are somewhat fewer than that. 0 turns either off.
- **Where an airport goes**: by a subway station (which has a place whether or not the subway is on), so the
  station is across the road from the terminal, trying the thinnest city first. The walled ground is 1,760 by
  340 m over at least four districts, none of them corporate core, on dry and nearly level ground, joined to a
  good stretch of dry land (small islands are left out for now, as nothing can tell whether a bridge reaches
  one). Never where a highway, interchange or giant wall runs, so highways go round it.
- **Round it**: the ground is levelled, a public road runs round the wall and streets end at it. The district
  past each end of the runway is open, waterfront or industrial (or open water). Buildings are kept low beside
  it and under the way in and out for 1 km, cranes too, and no landmarks stand near.
- **In it**: runway with markings, number and lights, taxiway, aprons, terminal with a forecourt open to the
  road, three hollow hangars in another district than the terminal, control tower, and three gates with
  checkpoints, which stand open. No aircraft or vehicles are shown.
- **Subway off**: the station's entrances aren't built, but their ground is still kept clear.
- **A skyport** is 160 by 120 m inside one district: three landing pads, a small terminal, a fence, one gate.
- **Maps**: the ground, runway and buildings are drawn, with the name on a gold diamond.
- **Find nearest** (debug): with `bolDebugTools` ticked on the World node, the teleport card (T) can look for
  the nearest airport, skyport, golf course, beach or any landmark and fill in the coordinates. Typing in the box over the
  list narrows it down (every word typed must be in the name).

**Golf courses** (Jyve, 2026-12-28; `city_golf.gd`, `city_golf_mesh.gd`, placed by `city_airports.gd`; tested in Godot in the cloud):

- **How many**: at most one in each square of about 200 districts (`CitySettings.intGolfCells`, 0 for none), as rare as a
  skyport. At least 450 m from where the game starts and 250 m from a skyport.
- **Where**: along the middle of two districts (680 by 340 m) or, four times in ten, three (960 by 340 m), on dry and nearly
  level ground, clear of highways, airports and placed roads. It is placed after them, so none of those ever move for it.
  It cuts the corners of a few districts more. A public road runs round it, streets end at that, and none run through.
- **In it**: nine numbered holes with fairways, greens, flags and lit tee signs; bunkers, three ponds you can swim in, trees and
  bushes; cart paths you can ride on, with gates in the hedge; a driving range with lit targets; gently rolling ground.
- **The clubhouse** stands by a forecourt with parked cars and carts. It has an address and orders pizza as often as twelve
  ordinary doors (`CityAddresses.INT_CLUB_ORDERS`).
- **Heights**: `CityGolf.height` shapes the ground on a 5 m lattice, and the drawn ground, the solid ground and
  `CityGen.ground_height` all use it.
- **Maps**: fairways, ponds, paths and clubhouse are drawn, with the club's name on a gold diamond.

**Graveyards** (Jyve, 2026-12-29; `city_graveyard.gd`, `city_graveyard_mesh.gd`; tested in Godot in the cloud):

- **How many and where**: 6 in 100 of the gothic districts and those in an Undead community (`CitySettings.fltGraveyards`,
  0 for none), which comes to about one district in 70 to 125. Each is a whole district with no street through it, one more
  of the whole landmark districts (`CityLandmarkAreas.Area.GRAVEYARD`), so a cell override can ask for one too.
- **In it**: a stone wall with iron railings, up to four gates with lanterns, two avenues (3.6 m) that cross at the
  mausoleum in the middle, narrower paths (2.6 m) every 46 m, a chapel beside the main gate, up to 64 tombs along the paths,
  rows of headstones, bare trees and lanterns.
- **Getting in**: the gates are 2.6 m wide between stone piers. A bicycle or hoverbike rides in, a car or van doesn't.
  Nothing stands or parks in front of them.
- **Orders**: tombs, chapel and mausoleum are addresses of the Undead ("Tomb 12, ..."). With one mausoleum among dozens of
  doors, it seldom orders. Missions leave these doors out, as a lent vehicle may not fit, but for those that go to a
  graveyard on purpose (`Mission.Where.GRAVEYARD`): see "The mausoleum (as built)".
- **Mist** is the vents' steam, slow, wide and low (`StreetModels.DIC_MIST`), so browsers have no new shader to prepare. How
  much: `StreetSettings.fltMist` (0 for none); headstones: `fltGraves`. Both are lowered on the web and phones.
- **Maps and Find nearest** show and find them; Find nearest goes to the main gate. Its list now runs from A to Z.

**Service stations and mountain roads** (`city_country.gd`; not run in Godot when written):

- **Service stations** (`fltServiceStations`, 0.35 of the highways that run through open country, and every one with a
  village within 4.2 km: "Farmland"): one on a highway at most, where the ground is dry, nearly level and 600 m or more from a village. An ordinary set of
  on/off ramps, a cross street under the deck, and a forecourt with pumps under a lit canopy, a diner and
  a 26 m sign. None in a walled city, whose loops are walls, and none if `bolRamps` is off.
- **Mountain roads** (`fltMountainRoads`, 0.5 of the service stations and villages near mountains): 4 m wide,
  with a passing place every 260 m, 0.9 to 2.6 km (as the crow flies) up to one lone farm, cabin, chapel,
  radio mast or observatory. Those from a service station have a few cottages at the start.
- **Their way** is looked for on a 50 m grid (A*): climbs over 6% and turns cost extra, and no step climbs more
  than 22% or turns more than about 80 degrees. It keeps off highways, water, the city and other villages. The
  road lies on the ground as it is (no cuttings), so short bits can be steeper and it tilts on side slopes.
- **Seattle preset**: no villages lie near its mountains, so mountain roads there start at service stations.
- **Maps and Find nearest** show and find both.

**Farmland** (`city_country_roads.gd`, `city_fields.gd`, `city_fields_mesh.gd`; Jyve's go 2026-12-30, tested in Godot):

- **Country roads** (`CityCountryRoads`, `bolCountryRoads`): 6.5 m, two lanes, no kerb. Each village is joined to its nearest
  neighbours and to the nearest service station (within 5 km), else to a wall gate or the city's edge, so you can always reach
  on/off ramps where there are any. A highway with no station by chance gets one if a village is within 4.2 km. Stations are
  joined on both sides of the highway; nothing crosses it but the road under its deck.
- **Their way** is looked for on a 70 m grid (A*, again at 35 m if that fails): round water, houses, steep ground, highways,
  walls, airports and golf courses, wandering a little so they are not ruler-straight. They are found around the district
  being made, from the seed alone, and kept (`objLock`); any district finds the same ones.
- **Farm tracks**: 3.6 m of dirt from each lone farm's yard to the nearest road, round its own buildings, with a mailbox at the
  end. A farm with no road within 1.8 km has none.
- **Traffic, the phone and the maps** know them: `CityRoute` and `TrafficGraph` read them from the district like any road
  (`Road.bolThrough` joins the pieces at a district's border).
- **Openings in the giant walls**: about one every 2.4 km out in the country, where the wall is straight and the ground level
  with a village in reach (`CityHighways._place_open_gates`), 16 m wide, each with a road through, and
  a door, guards and a way up like any other gate ("Highways and walls").
- **Fields** (`CityFields`, `bolFields`): an uneven, turned 150 m grid, some squares halved: pasture, ploughed, stubble, wheat,
  greens, rape, maize, orchard, solar panels, greenhouses, woods; on the plains mostly pasture, near villages and farms only.
  Between them hedges, lines of trees, fences or stone walls, with gaps for field gates. Crop rows are drawn by the ground's
  own shader (`blockout.gdshaderinc`: UV.x under -1.5), so there is no new material to prepare in a browser.
- **Things in them**: field gates (open or shut), hay bales, scarecrows, troughs, tractors, power lines; hedges, fences and walls
  can't be driven through. All six kinds of thing can be your own models (docs/OWN_MODELS.md).
- **Villages** have a name (`CityCountry.village_name`), on signs where the roads come in, and street lamps. "Village" is in
  Find nearest.
- **What it costs**: the first farmland district of a game takes longer, while the roads round it are found (about 9 s on a slow
  cloud machine, 2.5 s before); after that about 10 ms each. Meshing a farmland district: about 130 ms, 55 ms before.
- **What moved for the same seed**: airports, skyports and golf courses did not (12 squares each, seed 1 on Inland, Seattle and
  Miami). New: the stations near villages.
- **Check**: `tools/check_country_roads.gd` counts what is joined to what; `tools/check_highways.gd --country=N` drives the roads.
- **Open**: about one road in an area finds no way and is left out; a village with no highway within 5 km has roads to its
  neighbours only.

**Whole landmark districts** (`city_landmark_areas.gd`, `city_landmark_area_mesh.gd`; not run in Godot when written):

- About one district in 50 of the five styles below (`CitySettings.fltLandmarkAreas`, 0.02) is given over to one
  thing. Corporate core and Eixample have none: Jyve dropped the stepped pyramid and the unfinished basilica.

  | Style | District |
  | --- | --- |
  | Gothic | Crooked timber lanes: bent, narrow cobbled lanes through the blocks, between leaning half-timbered houses whose upper floors overhang the shops |
  | Mixed fringe | Walled slum: towers packed wall to wall, hung with cages and tin sheds, behind a patched wall |
  | Open | Night fairground: big wheel, coaster, big top, carousel, swing tower, helter skelter, dodgems (no cars), stalls, lit gates |
  | Waterfront | Shanty town: homes in stacked containers, beached boats, tin shacks |
  | Industrial | Refinery: flare stacks, columns, furnaces, gas spheres, tanks, pipe racks |

- Which districts they are comes from the ids alone, and `CityLayout.cell_plan` gives them their own block and
  street sizes, so neighbours still meet their streets and the map can find them without building them.
- Never the pizza shop's district, nor one near an airport or skyport, and no single landmarks stand in one.
- Each thing is a `Lot` with an `intPart`, placed after highways, shore and subway entrances have taken their
  space, and only where the block's own lots stood. Homes get addresses; rides and plant do not.
- `CityCellOverride.intLandmarkArea` forces one on a district of any style, or none.
- **Maps and Find nearest** show and find them by name.

### Peoples (as built, part 1)

Magic shows in who built a place, not in floating towers (Jyve, 2026-12-25). Part 1 is who lives
where, on the buildings the city already has; new building shapes come later.

- **Peoples** (`CityPeople`, `CitySettings.arrPeoples`): dwarves, elves, high elves, gnomes, goblins,
  trolls, orcs, dark elves, undead, a dark order, mindflayers and otherworlders. Humans are the
  default and look exactly as before.
- **Communities** (`CityCommunities`): each square of the district grid may hold one, a few blocks
  across, and it can run over a district border. Which people is a leaning by district style, never
  a rule. In one, 82% of buildings are theirs, 6% another people's and the rest human; outside, 3%
  are anyone's. Its size is worked out from `fltPeopleShare` (0.25: about 1 building in 4).
- **Slots**: wall, metal, trim and light, filled by each people. Walls are vertex colours; the rest
  are small tables in the buildings' one material, picked by a number carried in UV.x, so there are
  no extra materials, vertices or draw calls. Bands and uprights are drawn by the shader.
- **Light**: their colour is in most of their lit windows, door lamps, signs and lanterns, and in a lit
  line over the ground floor that washes the wall. The undead's wavers slowly.
- **Own seed** (`peoples`): nothing else in the city moves. Landmarks and landmark districts keep
  their own look.
- `CityCellOverride.intPeople` gives a district to one people or keeps it human. The F3 overlay says
  whose community you are over; `tools/city_map.gd --peoples` draws them.

### Peoples (as built, part 2a: dwarves, orcs, goblins) and the buildings' UV1

- **Shapes** (`CityPeopleMesh`): dwarven art deco (steps, fins, sunburst, brass crown), orc
  brutalism (slabs with dark gaps, blades, a blind tower with red stripes or checks, tusks), goblin
  dieselpunk (sawtooth workshops, piled up towers, pipes, tanks, chimneys, fans). `fltOwnShapes`
  (0.85) of their buildings; the rest, and lots on steep ground or too small, stay ordinary ones in
  their colours. They fill the lot at street level, so doors, shop fronts and addresses are
  unchanged, and keep to the lot's height but for masts and chimneys (none by airports).
- **Nightclub** (`Lot.bolNightclub`): `fltNightclubs` (0.5) of districts with an orc community and a
  fitting lot have one: an orc bunker with a troll's stave roof.
- **Finding them**: "Find nearest" on the debug teleport card.
- **UV1** (`CityMeshBuilder.arrays_building`): every building in the city, old and new, has UV1 in
  metres on the face itself, upright, never stretched, carried on round corners, pipes and tanks,
  with tangents for normal maps. Seams: one corner of each building, and between the sides of a cone.
  What UV1 carried before (window style, whose, seed, lit share) is in CUSTOM0, with what the part is
  made of (`Part`). Windows keep UV2.
- **Materials** (Jyve, 2026-12-25: one shader a type of material, no texture of its own for each group):
  `building_stone.tres`, `building_metal.tres` and `building_struts.tres` in `game/world/materials/`, with
  slots for a colour, normal, roughness and glow texture, metres a repeat (4, struts 2) and strengths.
  `CitySettings` "Materials" can point at others. The shaders share `building.gdshaderinc`.
- **Each group's tint and glow** are passed in as tables, so all of them share the three materials and the
  same stone reads as dwarven or orcish: `CityPeople` "Wall" (stone tint), "Metal", "Struts" (tints), "Tint
  and glow" (how much the tint replaces the texture's colours; how strongly the glow textures shine, in the
  group's light). The tint is measured against the texture's average, so textures need mipmaps. Humans take
  the building's own colour and the material's `tint_amount`.
- **What is which**: stone is walls, trim and roofs, and carries the windows, lights and small painted parts
  too; metal is caps, pipes, tanks, plates, roof kit, containers; struts is beams, braces, masts, lattice.
  A district's building mesh has one surface for each it uses.
- **Not textured yet**: glass, doors, awnings, wood, bone, small painted details, and the metal bands
  the shader draws on walls. Roofs share the stone texture. Highways, bridges, the subway and drains have
  no texture UV.

### One sheet for the buildings and your own models (as built, 2026-12-31)

- All buildings and the models that ask for it share one material, painted from one texture sheet
  (`SharedSheet`, `building_sheet.gdshader`). A district's stone, metal and struts are then one surface (`CityChunk._join`). With the option off, the
  three materials above are used.
- **The game's own sheet** (Jyve, 2027-01-01) is the default, so the game needs nothing installed: `game/world/materials/default_sheet/`, about 0.1 MB, drawn from
  numbers by `tools/make_default_sheet.gd` with the same kinds of stuff in the same places as Jyve's.
  Flat blocks and even lines only, apart from the small colours in the lower left: it must not look like the bought one (Jyve, 2026-12-31). Jyve's sheet can't be in the repo; it goes in `user_models/shared_sheet/` and is then picked in
  Options. Only the pictures in the material change, never the material.
- **Measured** (seed 1, dusk, downtown, 180 m up, all four ways): 465 to 488 draw calls in view become 376 to 399, and 302 to 405 for shadows become 240 to 308.
  One material by itself saves nothing: each mesh is a draw call of its own, whatever its material.
- **Repeating**: an area repeated inside one picture shows its neighbours at the edges from afar (its smaller copies mix them), so the
  areas are layers of a `Texture2DArray`. Both renderers have it. Models use the whole picture.
- **Telling a model from a building**: only buildings carry CUSTOM0. The seed in it is never 0, so a mesh with none is a model.
- **Fewer pictures**: normal x and y, roughness and metal are one picture, as a browser allows only so many in a material.
- **Paint on vehicles** (2026-12-31): in the areas listed in `SheetLayout.dicPaint`, the shader swaps the area's most common colour for the paint, by how much
  of it is in each spot, so rivets and gaps stay and edges stay smooth. The paint comes by vertex colour (`SharedSheet.let_paint`, `paint`, `KitColours`): a paint of
  its own, or none, or the copy's (the number in the traffic's custom data, or a parked car's colour). Not an instance uniform: the web has room for
  few of those, and every building with the material would take one.
- **The game's own vehicles** (2026-12-31, `SheetVehicles`): `traffic.gdshader` with `VEHICLE_SHEET` defined, so paints, stripes, lamps, wheels and blades are the same
  code. It lays the same area layers on by the vehicle's own sides, in metres, from where each point was before wheels and blades turn, so the meshes need no
  UVs. Glass and tyres are known by their colour. `FarLook` adds its haze on top. It is a second material beside the buildings', and saves no draw calls:
  each kind of vehicle is a mesh of its own. With the sheets off the plain shader is used, unchanged.
- **Windows** stay drawn by the shader: glass from one spot of the sheet, light from the columns of the glow map, each window at its own brightness.

### Peoples (as built, part 2b: elves, high elves, dark elves, the undead)

- **Shapes** (`CityPeopleMeshElves`, by the same rules as part 2a): elven art nouveau (round corners, bows,
  climbing vines, a flowing gable, bell domes, a bud of petals on towers), high elven Frank Lloyd Wright (level
  trays with ribbon windows set back between them, low wide roofs, a stone chimney block with leaded glass,
  copper edges), dark elven gothic (tiers, buttresses with pinnacles, a gable with a lit rose window, spires
  and steel thorns), and the undead's ruin of it (walls broken off, snapped spires, ribs of bone on the roof,
  many windows dark holes). Each has windows of its own (`WindowStyle` 12 to 15).
- **Cost**: about 320 to 940 triangles a building with 85 to 380 more close up, against 10 and 65 for a plain
  one. Over 64 districts round the origin (seed 11440), 2.55 million triangles instead of 1.79 million and an
  estimated 595 MB instead of 455 MB (since trimmed, see part 2c).
- **Finding them**: "Find nearest" on the debug teleport card.

### Peoples (as built, part 2c: trolls, gnomes, mindflayers, the Dark order, otherworlders) and the dragon tower

- **Shapes** (`CityPeopleMeshOthers`, by the same rules as part 2a): troll stave halls (plank walls in tiers
  under steep skirt roofs, corner posts, crossed prows over the porch), gnomish steampunk Victorian (bay
  windows, a gable or tower with a clock, pipes, cogs, chimney pots), mindflayer Gaudi (rounded corners, floors
  with swelling lips, a tiled hump of a roof with an eye and tentacles, clusters of spires on towers), the Dark
  order's art deco Egypt (battered tiers, pylons either side of the door under a winged sun, obelisks, gold
  edges, a pyramid on top) and the otherworlders' broken blocks (leaning pieces, beams through them).
- **Dragon tower** (`dragon_tower`): a corporate tower with a firelit hall open to the street near the top, a
  ledge to land on, scales of plate up its front, an eye and two horns. `CityCommunities` picks at most one a
  district, the best skyscraper lot of 90 m or more, in `fltDragonTowers` (0.12) of the corporate districts.
- **Window styles**: 32 now (`WindowStyle` 16 to 20 are new: STAVE, SASH, POD, TEMPLE, SHARD). The packed
  vertex data keeps the style's low four bits where they were and the fifth above the part number.
- **Trimming**: small parts of buildings under 30 m, in all three sets, moved to the "details" surface
  (`Site.objTrim`), which stops at 700 m and casts no shadow. Low undead and dark elf buildings went from
  about 410 triangles seen from afar to 55 and 80.
- **Cost**: over the same 64 districts 2.96 million triangles against 2.55 million before this set, and an
  estimated 670 MB against 595 MB. Drawn in a frame, in four test views: undead 513 thousand (was 881), dark
  elves 210 (205), elves 248 (194), high elves with mindflayers 638 (442).
- **Finding them**: "Find nearest" on the debug teleport card has the five peoples and "Dragon tower".

### Peoples (as built, part 3: walled blocks)

One block shut off from the street and held by one people: interlocked houses all round, one gatehouse (the
barbican), a courtyard and their own tower in the middle. Bridges across roads and gate towers over roads are
part 3b.

- **Where** (`CityWalledBlocks`): `fltWalledBlocks` (0.15, "Peoples") of the districts are meant to have one,
  by a roll on the ids alone. The block is the first, in seeded order, that belongs to a community, is at
  least 16.5 m from its middle to its nearest side, is not on ground that falls too much, and has no
  landmark, subway entrance or corridor. In a test of six 361-district areas about 1 built district in 10 got
  one, and all twelve peoples had theirs. At most one a district; the other districts' lots are unchanged.
- **Lots**: made in `make_cell` in place of the block's own, with `Lot.intWalled` (HOUSE, GATE, TOWER, YARD)
  and the block's type set to `COURTYARD_BLOCK`. The ring is 6 to 14 m deep. Houses turn and turn about low
  and high; the gatehouse is on one of the longer sides, 1.85 times the houses' height; the tower is an
  ordinary building of the people's (so it follows their shapes); the way in is paved, the rest planted.
- **Interlocking** (`CityWalledMesh`): a high house's upper floors reach 1.5 m over its lower neighbours, and
  stones lock across each seam. Those floors stand 0.12 m proud, so they are never level with a neighbour's
  gable (it flickered).
- **Gatehouse**: two towers 0.7 m out over the pavement and floors across between them, over a passage 4.8 to
  7.2 m wide and 5.8 to 8.2 m high that a car drives through (tested with a car-sized box). The arch, the
  light round it, the points of the portcullis and the tops are each people's own.
- **By people**: roofs, doors, windows and trim reuse the parts of 2a to 2c. Lamps in the courtyard burn in
  the people's light. UV1 is in metres as everywhere, and the stone, metal and struts materials apply.
- **Addresses**: houses have street doors and the tower's faces the gate; the gatehouse has no address and is on the map as
  "Walled block (dwarves)" and so on.
- **Cost**: from 3,000 fewer to 24,000 more triangles in a district that has one (ten measured: 11% more on average).
- **Finding them**: "Walled block" in "Find nearest" on the debug teleport card.

### Peoples (as built, part 3b: bridges between blocks, gate towers)

Buildings over the road, both of one people. A bridge is two floors across a street, between a tall house on
either side; one district has two neighbouring blocks joined, or three. A gate tower is a gatehouse the
street runs through, where it comes into the community: the buildings at its sides are the bases, and one of
the people's own towers stands on the floors between them.

- **Where** (`CityCrossings`): `fltBridgedBlocks` (0.14) and `fltGateTowers` (0.08), "Peoples", are the shares
  of districts meant to have them, by a roll on the ids alone; fewer have the room. Over three Seattle seeds
  (about 300 built districts each) 1 built district in 15 had bridges, a third of those with three blocks, and
  1 in 34 a gate tower; on the Endless preset (seed 1) it was 1 in 12 and 1 in 14. Both sides of the street must belong to the same community's people.
- **Kept off**: border roads (another district half draws them), highways, diagonals, water, airports, landmark
  districts, subway entrances and ground that falls too much. Gate towers are within 70 m of the district's edge.
- **Room below**: the building's underside is planned at 8.5 m or more over the highest bit of the road, and more
  in tall districts (bridges to 26 m, gate arches 12 to 15.5 m). Measured on every one of 141 districts' own
  triangles, the lowest solid part over the carriageway was 8.2 m up and the lowest lantern 6.9 m.
- **Lots**: one on each side of the street, cut out of the lots there as a landmark's is. `Lot.intWalled` is WING
  (a house at a bridge's end, with an address) or BASE (the side of a gate tower, without).
- **Mesh** (`CityCrossingMesh`): built once a crossing, not by lot, from the walled block's gatehouse and arches
  (`CityWalledMesh`) and the people's own building shapes on a raised pad. UV1 in metres and the stone, metal and
  struts materials apply. Hanging cables keep 5 m clear.
  A bridge's sides stand 0.65 m in from its houses' (`FLT_BRIDGE_IN`), so the two walls don't flicker at the joins.
- **Cost**: 2.4% more triangles on average in a district that has one (141 measured, from 1.4% fewer to 14.9% more). Not timed on a real graphics card.
- **With both settings at 0** the city is exactly as it was before (64 districts compared).
- **Finding them**: "Bridged blocks" and "Gate tower" in "Find nearest", and both are named on the map.

### The title screen (as built)

Jyve's go 2026-12-29, after NoisyRacer's: carrying on takes one press, and the settings only show for a new game.

- **With a saved game** Continue is the big button and has the focus, under the night, shift, map, credits and vehicle it
  carries on with. It leads to the start-of-shift screen, as after a break (Jyve's choice, rather than straight out).
- **Without one** it is Play, with the map and kind of game as last set, which the line under it names.
- **New game** (`NewGameMenu`): the map, Night shifts or Explore, the weather, and behind "More" the big loops, subway and
  sewers. Night shifts is the full night; Explore is every other time of night, asked for only then, as only the full night
  has shifts and is saved. If the picked city has a saved game it says that a new one replaces it at the first break.
- **A save for each city** (Jyve's go 2026-12-29). A city is a map and its city number, and has one saved game with its own
  nights, credits, vehicles and standing; the loops, subway, sewers and weather are kept in it, not part of which city it is.
  Continue carries on in the city saved last; "Your saves" (`SavesMenu`) has all of them. Change map says whether the city looked at has one. They are `user://saves/<map>_<number>.cfg`; the one saved game
  of older versions (`user://night.cfg`) becomes its city's by itself, and stays as `night.cfg.bak`.
- **Your saves** (`SavesMenu`, Jyve's go 2026-12-30): the maps on the left with how many saves each has; the picked map's
  saves on the right, the one played last first, with the next shift, credits, vehicles and when it was saved. Each can be
  carried on with, named or deleted. It opens on the map played last, and looking round changes nothing. A name is up to 32
  letters, kept in the save (`meta/name`), and belongs to the city: it stays through later breaks, and through a new game
  that replaces the save; an empty one gives the city number back. Deleting asks first, with "Keep it" ready, and is for good.
- **Change map** (`MapsMenu`): the regions, each with a picture, and the city number (the seed). Only "Use this map" changes
  anything, so looking round never sets off the land survey.
- **The pictures** (`RegionPicture`) are worked out from the region and seed on a worker, 26 km across: city by density, water
  and the bands. Streets, highways and airports are not on them.

### The terrain editor and maps of your own (as built)

Jyve's go 2026-12-31, part one: "but all done in game with sliders and live view". `game/terrain/editor/`.

- **Way in**: "Edit terrain live" on the right of Change map, for the map and city number looked at there. Back leads to the
  same card, on the map just saved if there is one.
- **The live view**: the bare land, the water and the main roads' lines, about 14 km each way, by day and with no fog. Height lines every 10 m,
  a bolder one every 50 m; roads steeper than 12% are striped. The land is made again on a worker as a slider moves.
- **Sliders** (`LandValues`): hill height, hill size, steepest road, small bumps, where the hills start and the mountains; one that does
  nothing on a map is off and says so. "San Francisco" sets hills of 80 m, 700 m across, and roads up to 20% (Claude's
  pick); "As it is" goes back.
- **"Show the city"** builds the real one, through the same `CityStreamer` as the world. Moving a slider goes back to the
  bare land at once and throws the city away over some seconds.
- **Saving** makes a map of your own (`OwnMaps`): the game's map it came from, a name and the values, in `user://maps/`. The
  game's maps never change. It is on Change map, New game and Your saves like any other, and can be edited again.
  One with a saved game can't be saved over or deleted, as the city under that game would change (Claude's pick). A
  number is never given out twice, so a save can't end up on another map.
- **Steep streets**: where a map's road limit is over 10% (`CityMeshBuilder.FLT_STEEP`), the ground, streets, paint and kerbs are cut
  along one grid of 12.5 m triangles, so they lie on each other; one-level buildings stand level with their street, on a plain
  wall down to the lowest ground; the small corner shops are built higher where the ground behind them rises. The game's own maps are
  under the limit and are built as before.
- **The compass** is the game's own (Jyve, 2026-12-31), left of the sliders. A map without mountains says how to get them.
- **New map** (Jyve's go 2026-12-31: "add that option to create a new map type with values"; `NewMapMenu`, `MapLayout`), on Change map: a map
  from scratch. It starts as Endless, a city all round. For north, south, east and west you pick city, sea, farmland, plains,
  desert or mountains and where that begins (sea from 1.5 km, the others from 2 km, so there is always a city round the start); then the
  city's size, lakes, and the mountains' height. The picture follows, with each direction named on it. It is saved as a map of your own with a
  `[layout]` part in its file. "Edit layout" opens it again and keeps its hills; on a map with a saved game that makes a copy.
- **Mountains on such a map** begin where the ground starts to rise. They reach full height 10 m further out for every metre of
  height (`FLT_RISE`), as the highways could not climb anything steeper. Where they meet the sea they come down to the shore over 2 km
  (`CityRegion.FLT_SEA_SLOPE`) instead of ending in a cliff.
- **Drawn land** (Jyve's go 2026-12-31: "is there a way to draw a curve", "add this and build"; `CityLandCurve`, `CityDrawnLand`, `LandLineEdit`):
  under "Made by" on New map, the land can be a line seen from the side: below 0 sea, 0 to 10 flat city, up to 30 hills, then mountains to 100.
  Past the line's ends the land carries on as it is there.
  - **Straight line** runs west to east. A second one, north to south, lifts or sinks the first: level, the land is the same all the way; dipped at one
    end, a peninsula runs out into the sea.
  - **Middle out** runs from a middle outwards: a big lake with the city round it and mountains for ever, or an island.
  - **Random noise** runs the line through noise, from its lowest spots to its highest.
  - **Wobble** moves the line up and down, and coasts to and fro, so a line that lies at 0 becomes scattered islands. It does less high in the mountains.
  - The player still starts at world 0, 0, so the land is slid along until flat city lies there: where the Start flag was dragged, or the nearest flat
    land, or else 2.5 km in from the sea on the widest flat stretch. The first kilometre round it is always flat land. With no flat land anywhere
    the map can't be saved, and the card says so.
  - Mountains rise about 9% at most (`FLT_STEEPEST`; the wobble adds some), so narrow ones come out lower than the slider says; the highways could not climb them else.
- **Pits, mounds, canyons and mesas** (part two, Jyve's go 2027-01-01; `CityLandform`, `CityLandforms`, `ShapesPanel`, `LandMarks`), on the
  panel's second page: put one where you look, click on the land to move it, and set its length, width, turn, depth or height and
  steepness; up to 12 on a map, saved with it. Each has its name and rim drawn over the land. What follows is Claude's picks:
  - *Open land* (canyons and mesas always, and pits at first): a hole or hill as steep as you like. No district it reaches into is built, and it
    stops 700 m from the start. Highways go over a pit or canyon on pillars, and climb over a mesa.
  - *Streets cross it* (pits and mounds): part of the hills, no steeper than the map's steepest road, so the city, its sewers included, goes down
    into it. A small one therefore comes out shallower than asked, and the panel says by how much.
  - *Water*: they stay dry. Within 650 m of water the ground never goes below the water, and only from 1,050 m is a pit its full depth.
  - *Subway*: its tracks already follow the lowest ground within 500 m along them, so they pass under a pit.
  - *Scattered canyons and mesas*, from NoisyTerrain: two sliders, over plains and desert only. They keep 700 m or more from where highways and giant
    walls run (`CityHighways.loops_away`), as mesas there lifted decks too high for their ramps. Villages avoid them.
- **Not in it yet**: rock colours on cliffs. Airports, golf courses and mountain lakes only show with the city.

### Night and dawn (as built)

Jyve's go 2026-12-26. Values in `game/world/night_settings.tres`.

- **Full night**: 9 pm to 6 am in three shifts of 20 minutes of real play (`intShifts`, `fltShiftMinutes`), the last `fltDawnMinutes`
  (5) of them dawn. It starts when the loading cover clears and stops while the game is paused. See "Shifts and the
  pizza place". For testing the dawn, set one shift as short as the dawn.
- **Machine time**: night from `fltNightFrom` to `fltNightTo` (20 to 6) on the machine's clock, with the same dawn just
  before the end. By day, Start shows `TooBrightScreen` instead of the city.
- **Frozen**: midnight, dusk, just before dawn, and midday for testing. They never end.
- **Dawn** (`CityNight.dawn_values`, 0 to 1): black, deep blue, a thin orange line in the east, the sun. The haze thins
  to under half. The moon fades out before the sun takes over the one DirectionalLight3D. After sunrise the city goes
  on into the morning. The look is set four times a second then, as each change remakes the sky's reflections.
- **The moon** (Jyve, 2026-12-28: "FAR bigger") is 26 degrees across, about 50 times the real one, at midnight, through
  the full night until it fades at dawn, and just before dawn. `night_sky.gdshader` draws it where the DirectionalLight3D
  shines from, so shadows point away from it. It is not the light's own size (`light_angular_distance`), which would blur
  every shadow. The rest of that shader is Godot's ProceduralSkyMaterial, and the looks without a moon came out the same.
- **End of the session**: `NightClock.night_over` (World's `nodNightClock`), once, as the sun breaks the horizon.
  Nothing here acts on it: that is the delivery game's (M11).
- **Clocks** on the gnomes' buildings all show the game's time (`NightClock.hour`; the frozen times stand still). The
  dial is one flat face and `building.gdshaderinc` draws the hands on it from one value for the whole city,
  `clock_hour`, set once a game minute (`World._update_clocks`), so no mesh is ever rebuilt for them.
- **Neon off street by street**: each street has one of 16 turns from its name (`CityMeshBuilder.street_turn`), so it goes
  off as one through every district it crosses. The turn is in four spare bits of the building vertices' CUSTOM0, so
  it costs no memory and one shader value (`neon_on`) runs it all. Neon is signs, lanterns, lamps on buildings and
  the peoples' lit trim; windows only dim, and street lamps and signals stay on. By day the neon is off.
- The low sun's shadows are the dear part: in the views tried, triangles drawn about doubled at sunrise.

### Shifts and the pizza place (as built)

Jyve's go 2026-12-27. Only on a full night: machine time can't wait, and the frozen times never move.

- **A shift** is 20 minutes, three game hours (9 pm to midnight, to 3 am, to 6 am). The time and what is left are under the
  compass. Three minutes before the end you are told.
- **When it runs out** the clock waits (`NightClock.bolWaiting`) and `CityDelivery` finds no new orders. You can finish
  what you have and stay out as long as you like; traffic, rain and light stay as they are.
- **The pizza place** (`CityHome`) is the pizza shop nearest the start, with a placeholder sign, awning and bay. The maps show
  it as a house with an H, "Home (pizza place)"; the phone's map has a Home button. After a shift, with no waypoint
  set, the way there is set for you.
- **The break** (`BreakScreen`): stop within 14 m of the door. The game pauses and saves (`SavedGame`, one for
  each city). Then get ready for the next shift (`StartScreen`, see "The start of a shift"), or stay out, or back to the title, where Continue carries on from there. After the
  third shift comes the next night, with its own weather and bands.
- **Not saved**: where your vehicles are.

### Deliveries (as built, first version)

Jyve's go 2026-12-27; tested in Godot in the cloud. `city_delivery.gd`, `delivery_order.gd`; all the numbers are in
`game/world/delivery_settings.tres`.

- **Picking up**: within 14 m of the pizza place's door the phone opens at its Orders app. Four to eight orders wait there (as many as you have room for, `intMostOffers` at most; more come in as you take them), each
  with its address, distance by road, pay and time. You can carry as many as your vehicle has room for ("Room in units"). Away from it you can't take any. One nobody
  takes is swapped after 4 minutes, while you are out. Only addresses with a way there by road are used, 250 m to
  1.5 km off in a straight line, or 700 m on a bicycle shift.
- **Which go together** (Jyve, 2026-12-28; `DirectionArrow`): beside each order's button is an arrow with its letters (N, NE, E and so on), the
  rough way there from the pizza place in eight directions, so orders the same way have the same arrow. It turns with the view like the
  compass: up is straight ahead of the camera. Orders you carry have one too, but only while you are at the pizza place. What the
  news says about an order has a line of its own.
- **Time**: 90 seconds plus the road at 6 m/s, from the moment you take it, so three at once run side by side. You are
  told with a minute left and when it is late. Time left and pizza are on the screen while you drive.
- **Delivering**: within 9 m of the door, on foot or in a vehicle slower than 4 m/s. Then the way is set to the order with
  the least time left, or home, unless you set a waypoint of your own.
- **Pay**: 10 credits plus 1.5 for every 100 m by road. In time there is a tip on top: half the pay for a pizza at 100%, less
  as it cools. Late there is no tip and 70% of the pay, falling to 30% at twice the time. It never falls further.
- **Pizza**: cooling takes 8% a minute, down to 10%; a crash takes more, down to nothing. It only changes the tip.
- **Shift over**: nothing new to take, but what you carry still counts, and its time still runs. At the break it stands still.
- **Credits** and the orders you carry are saved at the break, so only on a full night. The break shows what the shift earned.
  Garages take them: see the next part.
- With `bolDebugTools` ticked on the World node, G hands you an order near you.

### The start of a shift: vehicles, loadouts, boxes (as built)

Jyve's go 2026-12-28 for stage 1 of the vehicle plan; tested in Godot in the cloud. `game/loadout/`, `game/ui/start_screen.gd`; the prices, boxes
and the bicycle's range are in `game/loadout/loadout_settings.tres`.

- **When**: a full night opens at the start-of-shift screen once the city has loaded (a new game and Continue), and again after each break. The game is
  paused. Last time's vehicle and loadout are picked already, so one press starts.
- **The screen** (`StartScreen`): pick a vehicle, then one of its three loadouts. "Configure" changes the loadout's box, and buys one you don't have.
  A star (`*`) marks what is picked. A loadout is a box, an engine part and a gadget; see the next part for the last two and for "Trinkets".
- **Starting**: you stand in the pizza place's bay on your vehicle, near enough to take orders at once. The microlight waits on the road, for its wings; with the
  jetski you start on foot. A vehicle you came back on but didn't pick is put away; the phone brings it.
- **What is yours** (`CourierKit`): the bicycle, from the start. The car costs 600 credits. The hoverbike, jetski and microlight are not for sale: missions
  earn them ("Vehicle missions"), or the option below lends them. The phone greys out what isn't yours. Any vehicle you own can still be called in the middle of a shift.
- **Room in units** (Jyve, 2026-12-29: a bike 4, a truck 150, a pizza 1, "but options later to carry larger things"): every vehicle carries so many units, "Carries" in the
  vehicle editor (`VehicleRecipe.intCarries`; 0 is the usual for what drives it, `INT_USUAL_ROOM`). The bicycle, hoverbike, jetski and microlight take theirs from
  their recipes in the kit too, the car from `intCarCarries` in `loadout_settings.tres`. What there is to carry is a `CargoItem`, a file each in `game/loadout/items/`,
  with the units one takes; so far only the pizza. The phone and the list of orders show the units used, "3 / 4 units". That list has eight orders at most, those with the least time left, and
  counts the rest. Larger goods and bulk orders: the next part.
- **Boxes**: standard, free; big, a quarter more room than the vehicle has (`PizzaBox.fltRoom`; bicycle 4 to 5), 150 credits; insulated, no more room but pizzas cool half as fast, 250 credits. Bought once, a box can go
  in any loadout of any vehicle. The box picked at the start stays with you all shift, whatever you ride. The placeholders show it: a big box is
  taller, an insulated one has bands (not on the car). Carrying more than there is room for with another box, you keep them, but take no more until there is room.
- **Nearby deliveries**: a shift begun on the bicycle gets orders up to 700 m off in a straight line, any other up to 1.5 km. The food critic's order keeps its own limit.
- **"All vehicles, boxes and trinkets (for testing)"** on the options card lends you everything at once, also in the middle of a shift, and changes nothing you own.
- **Nights without shifts** (frozen times, machine time) have no start screen and nothing to earn: every vehicle can be called, as before, with the standard box.
- **Saved**: vehicles, boxes, loadouts and what was picked, at the break, at every purchase and as a shift starts. A new game writes nothing until its first
  break. An older save starts with the bicycle and keeps its credits.

### Larger goods and bulk orders (as built)

Jyve's go 2026-12-29 ("1 and 3 please"); tested in Godot in the cloud. Every number is Claude's pick. A file each in `game/loadout/items/` (`CargoItem`), picked up at the pizza place:

| Goods | Units each | In one order | Credits each, on top of the way | |
|---|---|---|---|---|
| Party pizza | 3 | 1 | 8 | cools |
| Catering trays | 2 | 5 to 30 | 4 | cool |
| Wedding cake | 12 | 1 | 90 | fragile; half as much time again |
| Drinks crates | 10 | 1 to 15 | 18 | a crash takes half as much off them |

- **How often**: 4 orders in 10 (`fltGoods` in `delivery_settings.tres`) are for one of these, if the vehicle you ride has room for it; otherwise for a pizza. An order is never larger than all the room
  you have, so a van gets the big ones and a bicycle only a party pizza now and then. When a shift begins with another room than the waiting orders were made for, new ones come in.
- **Fragile**: the wedding cake follows Jyve's words for the mission ("the slightest nudge and you get nothing"): 20 times the damage, and light touches count, from about 7 km/h into something. Under 90% whole
  the order is lost and you are told so. With "Crashes spoil pizzas" off, nothing happens to it.
- **On the phone** an order says what it is, the units, and if it is fragile; one that doesn't fit says how much room is left. The start of a shift says which goods each vehicle gets orders for.
- **In missions**: "Fill in from" in the mission editor sets what you carry from any of the goods, and "For each place" makes it a bulk job. New: Office catering (5 trays to each of 3 offices) and Crates for
  the bars (4 crates to one district). The wedding cake is switched on, with 12 units. A job is only offered while you ride, or are lent, something with room for it.
- **Not built**: the goods aren't seen on the vehicle. The two trucks with 150 units have been for sale since ("The nine metre trucks"): a full order of 15 crates fits only them.

### Faction upgrades and trinkets (as built)

Jyve's go 2026-12-29 for stage 2 of the vehicle plan; tested in Godot in the cloud. `game/loadout/` (upgrades), `game/trinkets/`. Every price and number is in
`game/loadout/loadout_settings.tres` and `game/trinkets/trinket_settings.tres`, and all of them are Claude's picks.

- **Standing**: a delivery with at least half its time left is a fast one, +3 instead of +2 (`faction_settings.tres`). At Trusted (30 of 50) a faction's
  upgrades go on sale, for good: they stay so if it likes you less later.
- **Upgrades** are bought once and fitted at the start of a shift, in any loadout of a vehicle they fit. One engine part and one gadget each:

| Whose | Upgrade | Place | What it does | Credits |
|---|---|---|---|---|
| Gnomes | Turbo | engine | boost 25% faster | 500 |
| High elves | Fuel saver | engine | a tank lasts twice as long | 350 |
| Goblins | Burn-anything tank | engine | half-price fuel, even from dry pumps | 300 |
| Trolls | Off-road grip | engine | more grip, higher kerbs, faster through a flood | 450 |
| Elves | Trim | engine | the microlight sinks and stalls later, and wind moves it less | 400 |
| Dwarves | Reinforced frame | gadget | crashes do half the damage | 400 |
| Orcs | Ram bar | gadget | hits with other cars do a quarter of the harm | 400 |
| Dark elves | Night sight | gadget, key | the city glows in ultraviolet | 350 |
| Humans | Police pass | gadget | checkpoints lift their arm as you come | 350 |
| Mindflayers | Foresight | gadget | the waiting orders on your phone, from anywhere | 300 |
| Otherworlders | Side step | gadget, key | 250 m along your way at once, once a shift | 600 |
| Undead | Everwarm box | box | pizzas hardly cool | 450 |

  The gadget key is X, right on the D-pad, or "Gadget" on a touch screen. The Dark order has nothing to offer yet.
- **Trinkets** (`CourierTrinkets`) are yours, not the vehicle's: at most two at a time, each with something for and something against, and one suit at a time.
  Change them on the start-of-shift screen, or with the phone's Trinkets app at the pizza place, where the shift's clock runs on. Away from there the app
  only shows them.

| Trinket | For | Against |
|---|---|---|
| Day of the Dead mask | Undead +2 standing a delivery | Humans 2 less |
| "I support police" flag | checkpoints three times as fast | Greenskins tip half |
| Dwarven beer badge | Shorts +2 | Others 2 less |
| Elven silver leaf | Elves tip 60% more for a pizza of 85% or better | nothing for one under 60% |
| Corporate lanyard | lockdown barriers open for your car, and routes go through | 1 less a delivery outside the corporate core |
| Rival chain's cap | 2 more orders wait | everything pays 10% less |
| Goblin goggles | Greenskins +2 | Elves 2 less |
| Odd glowing eye | Others +2 | Shorts 2 less |
| Nice suit, one for each faction | tips in the corporate core 75% higher | a crash or a minute of hard rain ruins it for the shift |

- **Shown** (`TrinketLooks`) on the placeholder person and riders; a car flies the flag from its roof. Each faction's suit has a pattern of its own (pinstripes, slanted
  bars, long curves, zigzags, checks, rings) as well as its colours. Your own models don't show them.
- **Odd requests** (missions that come by phone, `MissionRunner`) earn them: however the factions feel, now and then somebody asks for something on the phone's Orders app. Say yes, fetch the parcel at
  their door, and bring it to another in time and at least 60% whole. It takes no room from pizzas. Refused or failed, that trinket can come round again. A suit's
  comes only from a corporate door of a faction that likes you.

### Vehicle missions (as built)

Jyve's go 2026-12-29 for stage 3 of the vehicle plan; tested in Godot in the cloud. All the numbers and words are
Claude's picks. They are now three of the missions in `game/missions/list/`, to change in the mission editor (below).

| Vehicle | Who asks | With this news | Where the pizzas go | In time |
|---|---|---|---|---|
| Jetski | Elves | flash flood | doors in the flooded streets | 3 of 4 |
| Microlight | Humans | riot (new) | over the roofs of the towers in the corporate core | 3 of 4 |
| Hoverbike | Shorts | jammed main roads, lockdown or riot | crews down in the storm drains | 3 of 4 |

- **Asked**: once the faction likes you (10 of 50) and such news is on, the mission is on the phone's Orders app until the news is over. A shift in which you could have a mission,
  but with no news for it, gets some 60% of the time (`fltNewsChance`). The option that lends you everything turns the missions off: there is nothing left to earn.
- **Doing it**: fetch the pizzas at your pizza place (5 minutes; they take no room in your box), and the vehicle is lent to you, full and mended: bring it with the phone. The time is for the
  whole round. Only what you bring on that vehicle counts. The news stays on until you are done.
- **The stops**: the beam of light stands at the nearest one. A roof counts from 12 m under to 55 m over its top, within 38 m, so you can drop it in passing; towers are at most 180 m tall. In the drains
  the beam first shows a way down, then the spots in the tunnels; ride past within 6 m.
- **Without drains** (the title's "Sewers" is off by default) the hoverbike's stops are ordinary doors among the jammed or shut streets.
- **Earned**: three or more in time and it is yours for good, in the colours and pattern of whoever gave it (`PlayerModels.fit_livery`, the suits' cloth; placeholders only). Each pizza pays, and counts as a fast
  delivery to those people. Too few, and it goes back once you get off it; the next such news brings another try. A mission not done when the next shift begins is over.
- **Riot** (`NewsKind` "riot"): like the lockdown, every street into a corporate district is shut to cars, with burning drums beside the barriers and no triple pay. No rioters yet.

### The truck and the hearse (as built)

Jyve's go 2026-12-29 for stage 4 of the vehicle plan; tested in Godot in the cloud. The numbers and words are Claude's picks. Two more missions in
`game/missions/list/` (`truck_village.tres`, `hearse_wake.tres`), but these come by phone, news or not, once the faction likes you (10 of 50).

| Vehicle | Who asks | When | Where the pizzas go | In time | Pays |
|---|---|---|---|---|---|
| 4WD van | Greenskins | 9 pm to 4 am | cottages and farmhouses of a village out past the city | 3 of 4 | 90 each |
| Hearse | Undead | 9 pm to 5 am | doors in a Gothic quarter, at least 60% whole; hits harm it twice as much as a pizza | 3 of 4 | 60 each |

- **The village** (`Mission.Where.VILLAGE`) is one of the two nearest within 12 km of your pizza place (`fltVillageFar`). The Lake, Sea with lakes, Inland and Miami maps have some at about 7 to 12 km. Endless has none and
  Seattle's are about 17 km off: there it goes to doors 2 to 3.5 km away that are close together, Greenskins' first. The time is worked out at 22 m/s over 1.4 times the straight line, plus 90 s and
  25 s a stop: about 11 minutes for 8 km.
- **Asked** only if there is time for all of it in this shift, as what is lent goes back when the shift ends.
- **The 4WD van** is still for sale at 1800 credits, and the mission brings it for nothing. If you bought it, the mission still comes, once, and puts it in the Greenskins' stripes. To have it only from the mission, set its price
  to -1 in `loadout_settings.tres`.
- **The hearse** can't be bought. Black, with the Undead's chequers and a warm glow under the back windows. It has 55 units of room and is a warm box all by itself: pizzas cool at 15% of the usual speed in it (`VehicleRecipe.fltCooling`), times what your
  box does. 101 km/h, 141 with boost. It is not in the traffic.
- **Lent, not earned**: a vehicle that goes back is in nobody's colours again, also in a saved game (`CourierKit.unpaint`).

### Whole-shift missions, rare vehicles and repainting (as built)

Jyve's go 2026-12-29 for stage 5 of the vehicle plan, the last; tested in Godot in the cloud. The stories, vehicles, numbers and words are Claude's picks.

| Whole shift | Who asks | The four jobs, and what is lent for each | The rare vehicle | Top speed, with boost | Room, units |
|---|---|---|---|---|---|
| The merger | Humans | trays to offices (big van), contracts (coupe), pizza on roofs (microlight), sealed envelopes (interceptor) | Interceptor | 158 km/h, 238 | 10 |
| The long dig | Shorts | crates (small truck), crews in the drains, or at doors with the sewers off (hoverbike), a glass valve (car), hot rivets (dragster) | Dragster | 130 km/h, 246 | 6 |
| The midsummer feast | Elves | flowers (stretched van), lanterns on roofs (microlight), letters (jet bike), gifts (salt racer) | Salt racer | 148 km/h, 221 | 8 |
| The big fight | Greenskins | a stack of pizzas further off (4WD van), 12 things knocked about (six wheel van), a belt (scrambler), pizza (engine racer) | Engine racer | 137 km/h, 219 | 8 |
| The long procession | Undead | trays in a Gothic quarter (hearse), an urn (hearse), candles (big wheel bike), keys (armoured coupe) | Armoured coupe | 130 km/h, 188 | 18 |
| The stars are right | Others | the drains (hoverbike), mirrors on roofs (microlight), a humming box (tiny jet car), stones (rover buggy) | Rover buggy | 119 km/h, 178 | 14 |

- **When**: once a faction trusts you (30 of 50), half the shifts begin with one of them phoning (`fltWholeShift` in `mission_settings.tres`). You have two and a half minutes to answer. Nobody else asks you for
  anything until it is over, but ordinary orders go on.
- **One clock**: all four jobs have until the end of the shift, and every stop counts. All of them are found before you are asked, and it is only offered if about 1.1 times the time they take fits: they come to 11 to 16
  minutes of the 20. What breaks is fetched again, which costs time but not the mission.
- **The reward**: each stop pays, and the end brings 600 credits and 8 standing, and a chance of the vehicle, in the faction's colours: 40% the first time, 70% the second, always the third (`fltKeepChance`, `Mission.FLT_LUCK`).
  Once you have it that mission doesn't come again. If the shift ends first you keep what the stops paid, and they ask again another time.
- **The six rare ones** were in the traffic already and can't be bought. The first look is the faction's paint and stripes on the kit's body (`PlayerModels.painted`).
- **Repainting** is free, at the start of a shift, for any vehicle a mission brought you: once whoever gave it **and** their rival have both trusted you, it can wear the colours of any faction that has trusted you.
  Trust counts for good, even if standing drops later. The 4WD van and the others with stripes to pick keep that button instead, free from the start.
- **In the mission editor** a whole shift is a mission too, and its jobs are missions that come only as part of one: docs/MISSION_EDITOR.md.

### The mausoleum (as built)

Jyve's go 2026-12-29; tested in Godot in the cloud. The story, numbers and words are Claude's picks. `game/missions/list/deathday.tres`, **the Countess's deathday**:

- **When**: by phone, 10 pm to 5 am, once the Undead trust you (30 of 50), a third as often as the hearse's wake. It can come again.
- **What**: four pizzas from your pizza place to the nearest graveyard that has a mausoleum. Her three guests in the tombs eat first, then the Countess in the mausoleum. At the mausoleum too early, you are
  told that it comes last. All four have to get there, at least 60% whole.
- **The way in**: cars don't fit through the gates, so the Undead lend a hoverbike. It is not an earned one, and anything else counts too: a bicycle, or leaving the car outside and walking.
- **Time**: 12 m/s over 1.4 times the straight line, plus 90 s and 25 s a stop: about 7 minutes for 2 km. Graveyards were 0.1 to 4.3 km from 16 spots tried on each map. With none within 6 km
  (`fltGraveyardFar`) it doesn't come.
- **Pays** 50 each, 300 at the end and 6 more standing with the Undead.
- **In the mission editor**: "Take it to" has "Tombs in a graveyard, its mausoleum last"; with one place it is only the mausoleum.

### The mission editor (as built)

Jyve's go 2026-12-29; tested in Godot in the cloud. How to use it: [MISSION_EDITOR.md](MISSION_EDITOR.md).

- **One thing, a mission** (`Mission`): news, a job, or both, one file each in `game/missions/list/`. It has what a news event had (`NewsKind`) and a job on top. The 16 news events, three
  vehicle missions and nine odd requests were moved over with their numbers and words as they were.
- **Three ways to come**: as one of the night's news; with other news (a shift in which you could have such a job, but with no news for it, gets some 60% of the time); or by phone, now and then through the
  shift. One job of the first two kinds and one by phone can be under way at once (`MissionRunner`, two of them).
- **Any mix of effects** in one mission, where the city has a place for it; the editor says which can't go together. A phone job that changes the city only comes when nothing is in the news.
- **Damage**: three modifiers, felt while the job is under way. What you carry: above 1 light touches hurt it too. Your vehicle. And what you cause: how hard cars and street things are knocked about (at most 3
  times the usual) and how long the cars stand. What can be wrecked, and by what: "The tank and the damage bill".
- **Knocking things about** is a job of its own kind: so many cars and street things in one area, in a time.
- **Lent vehicles** can be any land or hover vehicle of the kit or the vehicle editor (`CityPlayer.Mode.LENT`, measured from its recipe). They are never yours to keep that way, but the shop can sell them (below).
- **Try it** (`MissionTry`) starts the world with the mission under way and saves nothing.

### The tank and the damage bill (as built)

Jyve's go 2026-12-29 (the idea: "'modifier to caused damage' as driving around in a tank in a certain area might be the mission"); tested in Godot in the cloud. The numbers are
Claude's picks.

- **"Borrow a tank"** (`game/missions/list/tank_rampage.tres`): the Greenskins phone once they like you, between 10 pm and 4:30 am. You are lent a tank and have six minutes to do 12,000
  credits of damage in one part of the city, 300 to 900 m from your pizza place. It pays 400 credits and 5 standing, and the tank goes back.
- **A new kind of job**, `Mission.Job.WRECK`: a damage bill. Every wrecked thing adds its price: a saloon about 400, a van 600, a phone booth 250, a bin 15
  (`game/missions/wreck_settings.tres`; cars go by their weight). A dent in something too big to crush is 50, leaning on it nothing, and nothing counts twice.
- **You flatten things** (`Mission.bolWrecks`, on by itself for a damage bill) can be ticked for any job. Cars up to 4000 kg, parked or driving, are crushed and lie there dark, some of them burning; those that were
  driving are towed away after 30 seconds. Booths, hydrants, benches and the like are torn off and fly, and are not in the way any more. Each car takes 12% of your speed. Buses and big trucks still stop you.
  Buildings can't be damaged. A crushed district is whole again once you have been far away.
- **The tank** is a recipe of the vehicle kit (body `tank`): 54 km/h, 68 with boost, turns nearly on the spot, and takes a tenth of the usual damage in this mission. The gun is only for show. It is not for sale and never in
  the traffic.
- **Solid street things** have a collision shape of their own for each district, apart from its buildings', so that one box can be taken out (`CityChunk.clear_solid`).

### Striped cars and vans, and the vehicle kit (as built)

Jyve's go 2026-12-28 ("both parts please", then "yes please, lets start building" for the kit); tested in Godot in the cloud. From Jyve's pictures,
without real names or logos.

- **In the traffic**: an eighties coupe with scoops, a lifted 4WD van, a low fastback, a boxy two-door, a wagon and a big van with portholes, and a
  wedge of a race car (rare, and among the street racers), in white, black or olive.
- **Stripes** (`CarStripes`, `car_stripes.gdshaderinc`): every faction has its own shape as well as its own colours, so they can be told apart
  without the colours: humans, lines that kick up at the back; Shorts, three slanted blocks; elves, a sweeping curve; greenskins, a zigzag; undead,
  chequers; the others, rings. Besides those, three thin classic lines, or none. In the traffic, most wear those of the faction whose district they come out in.
- **Yours to buy** at the start of a shift, with the stripes picked there for free (only looks: factions don't mind yet). All but the car cost what their parts do (`kit_costs.tres`), at first:

| | Credits | Top speed, with boost | Room, units | |
| --- | --- | --- | --- | --- |
| Car | 600 | 101 km/h, 151 | 20 | |
| Coupe | 1400 | 122 km/h, 184 | 14 | a quicker car |
| Wedge | 3500 | 151 km/h, 227 | 8 | the fastest |
| Big van | 1600 | 90 km/h, 126 | 60 | the slowest |
| 4WD van | 1800 | 97 km/h, 136 | 45 | grips hills, climbs kerbs, over twice as fast through floods |

  You can't move to a vehicle without room for what you carry. The 4WD van is the off-road truck of the vehicle plan: bought, or earned from the Greenskins (see "The truck and the hearse").
- **The kit** (`game/kit/`): a vehicle is a recipe (`recipes/*.tres`): a body, wheels, and parts on the body's named mounts (Engine, Roof, Wing,
  Mirror...). Change one in the Inspector, or duplicate it for a new kind of car and add it to "More vehicles" in `traffic_settings.tres`. Any part can
  be your own model, and so can new ones: docs/OWN_MODELS.md. All of a recipe is joined into one mesh while loading, so each kind is
  still drawn in one go. Up to four axles, or two wheels in line; the back wheels can differ from the front ones.
- **Turning wheels** (Jyve, 2026-12-30): in the traffic `traffic.gdshader` turns the kit's wheels by how far each vehicle has gone (`TrafficCar.fltWheelTurn`), still
  in one go for each kind. The older box-shaped traffic (saloon, bus, lorry...) has plain black wheels with nothing to see turning, so those stay still. Traffic's and your
  own wheels turn at most 0.04 of a turn a frame (`CarController.FLT_WHEEL_STEP`): at speed, spokes would otherwise seem to stand still or go backwards, as in films.

### The cyberpunk vehicles and the era option (as built)

Jyve's go 2026-12-29 ("add the editor first, so can create the 30 cyberpunk vehicles, and add the era options"); tested in Godot in the cloud. From Jyve's 30
pictures, without real names or logos. All 30 are recipes of the kit, with 20 new parts (three of them wheels) besides their bodies, and open in the vehicle editor.

- **Every kind has an era**: old (the seven striped ones), contemporary (saloon, van, bus and the like) or futuristic (these 30). The option
  **Road vehicles** picks: Mixed (the usual), Old, Contemporary or Futuristic. It changes the traffic at once as cars come and go, never what
  you own or can buy. Buses run in every era. If a band's own vehicles (racers, say) have none of the era, it takes the era's ordinary ones. Police
  always have a car to chase in: the interceptor in Futuristic, either in Mixed.
- **City traffic** (any road): wide sports car, crew pickup, off-road coupe, tiny jet car, long hood car, stretched van.
- **Highways only** (Jyve, 2026-12-29: the larger trucks are too big for the streets): the hauler and the tanker. They keep off exits, and fade out where
  the loaded highway ends. In Mixed they are half of the highway's big trucks, in Futuristic all.
- **Outside the city only**: long buggy, small truck, six wheel van, giant camper, rover buggy, open buggy, salt racer, armoured coupe, raised camper, desert
  hauler. They drive on the highways there and on the villages' 6.5 m lanes, which had no traffic before.
- **Only with a band**: engine racer and dragster (street racers), interceptor (police).
- **Police checkpoints and lockdowns** (News): an armoured truck instead of the police car, and an armoured carrier behind a lockdown's row. Always in
  Futuristic, at about half in Mixed, never otherwise.
- **Yours to buy**, 15 of them (`PlayerVehicles`). Prices are what their parts cost; all the numbers are first guesses:

| | Credits | Top speed, with boost | Room, units | |
| --- | --- | --- | --- | --- |
| Long buggy | 2800 | 122 km/h, 165 | 12 | desert buggy, grips and climbs kerbs, fast through floods |
| Small truck | 1500 | 86 km/h, 121 | 40 | tough, kerbs and floods |
| Six wheel van | 2400 | 94 km/h, 122 | 70 | goes nearly anywhere |
| Giant camper | 3600 | 83 km/h, 112 | 80 | highest kerbs |
| Hauler | 9000 | 79 km/h, 99 | 150 | nine metres long; see "The nine metre trucks" |
| Tanker | 8500 | 83 km/h, 99 | 150 | the same, heavier, with the biggest tank |
| Tiny jet car | 1700 | 90 km/h, 198 | 8 | the boost more than doubles its speed, and empties the tank soonest |
| Stretched van | 2200 | 119 km/h, 166 | 50 | low and fast |
| Scrambler | 1100 | 119 km/h, 166 | 5 | kerbs and bad roads |
| Fat tyre bike | 1400 | 126 km/h, 176 | 8 | grips best of the motorbikes |
| Big wheel bike | 2600 | 144 km/h, 202 | 7 | slow to turn |
| Sleek bike | 3200 | 151 km/h, 219 | 5 | turns sharply |
| Light bike | 4500 | 166 km/h, 248 | 4 | the fastest motorbike |
| Jet bike | 3800 | 173 km/h, 294 | 5 | hovers, over water too |
| Jet pod | 5200 | 194 km/h, 311 | 4 | the same, faster and slower to turn |

  Motorbikes drive on the bicycle's controller, the jets on the hoverbike's. Motorbikes and jets may go down into the sewers, but none of the 15 onto the train.
  Each wears its own paint, so no faction stripes. The start screen shows them from the side. The phone lists only those you have. A vehicle's body is
  made the first time you want it, which keeps loading short; the traffic's 23 new shapes add about half a second to loading (in the cloud).
- **The nine metre trucks** (Jyve, 2026-12-29: "Yes, put them on sale"; the numbers are Claude's picks): the hauler and the tanker, the only ones with 150 units of room. In the traffic they still keep to
  the highways; you may take yours anywhere. They turn in about 10 m, so go wide round a street corner. The others roll on a ball in their middle and only that meets walls, which would leave up to 3 m of these
  in a building: their nose, tail and sides feel for walls and cars too (`CarController.fltHalfLength`, `_feel_ends`; on for any vehicle longer than 8 m, `PlayerVehicles.FLT_LONG`). They stand further out at the pizza place, along the kerb, as the
  awning is lower than their roofs (`CityHome.FLT_BAY_LONG`), and are longer than the bay's marking. A vehicle called while a truck is in the way comes further off.
- **Two-tone paint**: a recipe has a second colour, for the parts of a body made for it.

### The vehicle editor (as built)

Jyve's go 2026-12-28; tested in Godot in the cloud. How to use it: [VEHICLE_EDITOR.md](VEHICLE_EDITOR.md).

- **A scene of its own** (`game/kit/editor/vehicle_editor.tscn`, F6), not reached from the game. It writes recipes into the project
  (`game/kit/vehicles/`), so it only saves when run from Godot.
- **Controllers**: a recipe says what drives it: car, hoverbike, jetski, microlight, bicycle, or motorbike (the bicycle's controller with
  `motorbike.tres`: 130 km/h, 181 with boost). The kit got a body and parts for each. The game's own bikes, jetski and microlight are still
  `PlayerModels`' placeholders.
- **Costs** (`kit_costs.tres`): one per part, and a vehicle's is their total. The first numbers are placeholders, set so the coupe, wedge and vans come to
  the shop prices there were. Since then the shop asks those totals for these four (Jyve, 2026-12-29): -2 in `pckPrices`, `loadout_settings.tres`.
- **Colours** are part of the mesh, so a vehicle of its own colour is still one draw in the traffic.
- **In the shop** (Jyve's go 2026-12-29): one ticked "In the shop" (`VehicleRecipe.bolForSale`) is for sale at the start of a shift for what its parts cost, and is
  then a vehicle like the game's own. Not those driven as a jetski or a microlight, which are single bodies made for the game's own.
  `PlayerVehicles.load_own` finds them when the world starts and numbers them after `CityPlayer.Mode`'s own, so every loop over vehicles goes through
  `CityPlayer.vehicles()`. Those numbers move as you make more, so a saved game also keeps their files, and `CourierKit._renumbered` and
  `VehicleWear.restore` go by those. One that was bought stays yours when it is no longer for sale, and is remembered while its file is gone.
- **Not yet**: motorbikes in the traffic, picking the stripes of your own vehicles in the shop.

### Flying craft (as built)

Jyve's go 2026-12-30 ("start round 1"); tested in Godot in the cloud. The parts, the editor and the game's own combinations; what flies over the city is
in "Everyday craft in the air (as built)" below. Look: cyberpunk and Shadowrun, from
Jyve's 20 pictures, without real names or logos. How to use it: [VEHICLE_EDITOR.md](VEHICLE_EDITOR.md) "Flying craft".

- **Made from the vehicle kit**: 20 hulls (`KitFlyer`) and 39 parts (`KitFlyerParts`), all swappable. A recipe driven as `FLYING` has a **role** (`FlyerRoles`), which says where it flies,
  which hulls it may have and whether it may show weapons (police and private security only; the rest have empty mounting points).
- **The game's own** (`FlyerMaker.make(role, number)`): a hull for the role, one of that hull's ways to fly, then the rest from what fits, and colours. The same number always gives the same craft, so the
  traffic only needs to keep a number. It takes about 10 ms, 25 ms for a cargo ship.
- **Safe** (`FlyerCheck`), measured on the real parts, so your own models count too: something lifts it, the same on both sides and near the middle (a plane has wings, a blimp gas); turning blades hit nothing; no two
  large parts share a place; nothing hangs under the landing gear. One that fails is made again, and the plainest of each hull always passes.
- **Skids, not wheels** (Jyve, 2026-12-30): everything the game makes up lands on skids, but for planes (they need wheels for a runway), skycranes (their long legs stand clear of the container), cargo ships (feet) and blimps. The ready-made ones too. Wheels and feet are still parts in the editor.
- **29 ready-made ones** in `game/kit/recipes/`. Costs of parts are guesses.
- **Heights** (Jyve): personal craft and taxis between the towers, larger ones just above the roofs, couriers higher, cargo ships highest.
- **Not yet**: flying one yourself.

### Everyday craft in the air (as built)

Jyve's go 2026-12-30 ("ok, round 2 next then please"); tested in Godot in the cloud. Code: `game/air/`. Numbers: `air_settings.tres`; those are Claude's picks.

- **Four kinds**, lowest first (Jyve's order): personal craft (30) and air taxis (20) go between the towers from roof to roof; larger craft (6) pass just above most roofs, slowly over the city and fast outside it;
  rocket couriers (5) go high and nearly straight between corporate towers, with a glowing trail. None carries weapons. Fewer late at night, never under 60%; light quality has about a quarter as many.
- **Roof pads**: some flat roofs have a lit pad, with an H, a ring of lamps and a hut or machinery beside it. Towers over 110 m only have one if they are corporate; those are the couriers'.
  A craft rises, turns, flies off, and lands on another the same way in reverse. It waits above a pad you stand on.
- **How they find the way**: each district keeps the highest point of every 10 m square (`SkyTops`), joined into a map round you (`SkyMap`). A flight is planned whole on a worker (`AirPlan`): round the towers,
  corners rounded, clear of buildings and of the other flights. The game then only reads where each craft is. When new districts load, flights that go through something new are ended if it is still ahead.
- **Floating origin**: flights are kept from a base in world metres, so a shift moves nothing. A jump of over 500 m starts afresh.
- **Cheap to draw**: one MultiMesh per design with the cars' shader, no shadows, no real lights; the five nearest are solid and push you aside.
- **Lamps**: red on the left, green on the right, as on real aircraft, and a flashing one on top and under.
- **Turning blades**: the materials `Blades` and `SideBlades` (OWN_MODELS.md) turn in the shader.
- **Skimmers** (Jyve, "skimmers landing at the skyport, taking off, and flying over the city"): a kind of their own, 5 of them, over the roofs from one side to the other. Where there is a skyport they land on
  its three pads and leave again, on a slant if nothing is in the way, else straight up (`AirKind.Route.PORTS`). They fly with everything else here, so they keep clear of it all.
- **Not yet**: sounds, crashes with them, hiring one.

### Blimps, docking spires and flying cranes (as built)

Jyve's go 2026-12-30 ("go for the round 3 of builds"); tested in Godot in the cloud. Code: `game/air/blimps/`. Numbers: `blimp_settings.tres`; those are Claude's picks, but for the 10x size and the 1.5x height, which are Jyve's.

- **Cargo blimps** (6 round you): the blimp from the vehicle kit, as it was (Jyve: "keep the existing blimps, they look good"). The slowest of the craft, 9 m/s, climbing 2.6 m/s. Most go from mast to mast and stay docked for 2 to 6 minutes, some drift by.
- **Docking spires**: a lit mast on about 1 in 20 corporate towers of 200 m or more, and two low ones beside each airport's runway, where the blimps come down.
- **Skycranes** (4 round you) work at container yards and quays: they hover, let down a rope, lift a container, carry it over and set it down. About a quarter hang under a small blimp. The containers they move are their own; the stacks stay as they are.
- **Massive blimps**: rare, 10 times the size (`fltMassive`), with a short runway, an airport's control tower and lamps on top, and a gantry with hoists underneath. They drift at 5.5 m/s along the highways' curves, at 1.5 times the height
  of the skyscrapers near their way, until over a port. There they pause for 8 minutes and lower containers, then go on. With highways switched off they follow where the highways would have been.
- **Seen from far off**: a massive blimp is drawn out to several kilometres, fading into the haze (`FarLook`); the everyday craft fly round it (`AirGiant`).
- **Clear of each other**: flights are planned whole on a worker over the same map of heights as the everyday craft. Cargo blimps stay out of the strips where airliners come in.
- **No adverts yet** (Jyve): they come later, together with billboards round the city.
- **Landing on a massive blimp** (Jyve, 2026-12-31: "the player should be able to land and get off to make a delivery here"; `BlimpDeck`): the runway on top is solid. Hoverbikes, jet bikes and the
  microlight land there, and you get off and walk about. Whatever is near the deck is carried along with the blimp, fading out round it, so standing, walking and landing feel as on the ground. What you
  leave there stays where it stands and flies on with it. Only what flies can be called up there. A pad by the control tower fills up and repairs ("Landing pads" under garages), so nobody is stranded.
  Fall off and you are put back on the ground, with whatever you carried spoiled.
- **Supper for the tower** (`blimp_tower.tres`): a rare, well-paid job by phone, only while a massive blimp is within 5 km of your pizza place (`fltBlimpFar`). Four pizzas for the lit door marked DELIVERIES at
  the foot of the control tower, on foot; they lend a hoverbike if you have none, and it stays with you until you are down again. The marker, the distance (with how high up it is) and the map follow the blimp. The maps show each
  massive blimp as a long badge with a B. The mission editor has it as a place: "The door on top of a massive blimp", with "Blimp up to".
- **Not yet**: sounds, crashes with them.

### Police, private security, ambulances and limos (as built)

Jyve's go 2026-12-30 ("go for the round 3 of builds"); tested in Godot in the cloud. They are four more kinds in `air_settings.tres`; the numbers are Claude's picks.

- **Police** (4) and **private security** (3) patrol: over the roofs to a place, down lower, and hover there for 25 to 60 seconds, swaying a little. Then up, a slow turn, the nose goes down, and only after that do they
  move off (`fltTiltFirst`, `fltTilt`). They pick streets and squares where they can come down lowest; police go to the news' checkpoints, lockdowns and closed roads first. Weapons are for show.
- **Searchlights** (`AirSearch`): each sweeps the ground under it, or the way ahead in flight. The beam ends where its middle falls, on a street, a roof or a wall, and slides
  there over an edge. Off by day.
  - *What is in the beam is lit up* (`searchlight_lit.gdshader`, everywhere): a hull round each beam, whose pixels ask the depth picture what is seen there and light it if it is inside the cone and faces the lamp. So the light
    spills over ground, walls, roofs and cars at once and has no flat patch to flip at a wall. Godot's own decals would do much the same, on the web too since 4.8, though the class docs still say not, but see "Marks on the streets" for what they cost there. It goes on a few metres past the beam's end and casts no shadows.
  - *The beam itself* fades out over the last 5 m before what is behind it, or its skins would draw rings on the wall.
  - *Shadows* (Jyve, 2026-12-30; options card, Picture, "Searchlights throw shadows", off by default): the two nearest beams within 260 m are real lights and do most of the lighting instead, with shadows, as brightly however long the beam is. The shader keeps a third of its light
    there, so that dark things still light up. The shadow atlas goes to 32 bits meanwhile: with 16, a wall that a long beam grazes shadows itself in bands. They hand over to the shader
    smoothly further away or as another beam gets nearer. Not on phones and the web. Godot 4.8's new contact shadows are for the sun and moon only, so they do nothing here.
- **Ambulances** (3): white, fast and smooth over the roofs, in from out of town to a corporate pad. The back hatch swings up, light falls out, it shuts again after 20 to 30 seconds and off they go, mostly out of town. The sign is a made-up
  company's heartbeat, not a red cross, which is protected.
- **Limos** (4): glossy black, level all the way, from one corporate pad to another (`SkyMap.arrCorporate`), so there are none where there are no such pads. Half of them have two private security craft, 30 m before and behind and 11 m
  higher, that hover by the pad while it stands there. The three flights are planned together (`AirPlan._escorts`).
- **Not yet**: patients and stretchers, sounds, weapons that do anything, being chased or searched for.

### Planes and cargo ships (as built)

Jyve's go 2026-12-30 ("go for the round 3 of builds please"); tested in Godot in the cloud. Code: `game/air/airports/`. Numbers: `airport_settings.tres`; those are Claude's picks.

- **Passenger planes** land, roll off the runway and round to the five stands at the terminal, nose to the building, stay one to three minutes, are pushed back and leave.
- **Cargo planes**, a new wide hull with a high wing (`body_freighter`), do the same at the hangars, and stand inside the two outer ones. All planes have wheels.
- **Container ships** come straight down on the apron before the middle hangar. Two loaders that drive themselves fetch containers from under it into the hangar. It lifts off, goes out along the runway's line,
  climbing about 75 m in every kilometre, and flies on to another airport if there is one near enough, else over the horizon. Up to two more pass at 800 to 960 m, wherever you are.
- **Seen from far off**: drawn up to 9.5 km away with `FarLook`, so a ship is seen climbing for minutes. On the ground they are only drawn as far as the city is built round you.
- **How steeply**: the city is in the way near some airports, so each has its own slopes, just enough for the buildings under the runway's line up to 6 km out (`AirportLines`). They land over the lower side.
- **Nobody meets**: a move is planned whole, runway and all, and starts when the runway is free and nobody comes near. The everyday craft go round all of them (`AirTraffic.arrGiants`). Planes and ships start only when their
  whole way is clear of whatever else is in that list, such as blimps (`AirportPlan.arrGiants`). Ships cross the city over 700 m up, but for the runway's own line.
- **You**: a plane that rolls stops for you, up to 25 seconds, unless one is just landing or taking off. A ship waits above you. The nearest four are solid while slow; one at full speed passes through you.
- **When**: thinned out with the traffic, none with Traffic off; light quality has three stands, one hangar and fewer designs.
- **Not yet**: sounds, passengers or bridges that move, crashes with them, hiring one.


### Crashes, garages and factions (as built)

Jyve's go 2026-12-27; tested in Godot in the cloud. Numbers in `wear_settings.tres` (`game/player/`), `garage_settings.tres`
and `faction_settings.tres` (`game/world/`).

- **A crash** (`VehicleWear`) is a hit on a wall, a car or a parked vehicle that is hard enough ("How hard a hit is"; `HitFeel.FLT_CRASH`).
  On Forgiving the hardest does 40% damage, takes 35% off every pizza you carry and stops the engine for half a second; Normal
  stops it for up to 2.5 seconds, Tough does 60%, 50% and up to 3 seconds. Landing at more than 9 m/s is a crash too
  ("Landings" in `wear_settings.tres`). Kerbs, bumps and hard braking are not.
- **Damage** adds up to 100% and takes top speed away evenly, down to 40% (65% for the microlight, so it still flies). It never stops you.
- **Smoke** comes from the engine after a crash that leaves it with more than 50% damage (`fltSmokeFrom`; Jyve, 2026-12-28). It thins out
  and is gone after 3 minutes, or as soon as repairs bring the damage down to 50%.
- **Options card, "Driving"**: how hard crashes are ("Crashes option"), "Spoil the pizzas" and "Damage the vehicle", each on or off. With damage off there is no stall,
  no smoke, and old damage doesn't slow you.
- **Fuel**: full throttle empties a car in 12 minutes, the hoverbike and jetski in 10; a boost burns double. The
  microlight keeps its own tank. The bicycle needs none. At 20% the gauge says LOW. Empty, all but the microlight crawl on at 30%; the microlight has to
  glide down.
- **Garages** (`CityGarages`): a forecourt with pumps under a canopy on the street, and behind it a shop and an open repair bay. In a quarter of
  the city's districts (`fltGarages`) and in every one with a pizza shop where one fits, with the shop near it, so there is nearly always one by your
  pizza place. The maps show a round badge with a G. The models are placeholders made in code (`city_garage_mesh.gd`).
- **Water garages** (Jyve, 2026-12-27) are for the jetski: the ferry terminal's hall made over, at the end of a pier. Pumps along both sides of the
  pier, under canopies, and a dock in the pier's end that you ride into for repairs. In two shore districts out of five (`fltWaterGarages`)
  where one fits with open water round it, so about one in three; `CityPort` puts it between the other piers, or in place of a plain one. The maps show a W.
- **Landing pads** (Jyve, 2026-12-31: "if a flying vehicle lands on it, it should be able to be used to repair/refuel"): the three pads of a skyport, two new ones before each airport's control tower, and the one on
  top of a massive blimp. Any pad, once you have stopped on it, gives fuel and repairs in the one spot, for the hoverbike, jet bikes and microlight only, from the same phone screen at the same prices. The humans run them,
  and a fuel shortage doesn't touch them. A post with a hose and a FUEL + REPAIRS sign stands beside each. The maps show an S. On something that flies, the phone's nearest garage may be a pad.
- **Using one**: stop at the pumps for fuel, in the bay (or the dock) for repairs. It looks after the vehicle you are on; on foot, the nearest one you
  left standing there. The phone opens at Vehicles, where you pay. Credits go as it fills, so you can drive off halfway or run out of credits and
  keep what you paid for. A full tank is 15 credits and 10 seconds, a repair from 100% damage 60 credits and 24 seconds; the bicycle a quarter.
  The service stations by the highways have a workshop beside the pumps for repairs (Jyve, 2027-01-01).
- **Factions** (`CityFactions`): Humans; Shorts (dwarves, gnomes); Elves (elves, high elves, dark elves); Greenskins (orcs, goblins, trolls);
  Undead (undead, Dark order); Others (mindflayers, otherworlders). Rivals: Humans and Undead, Shorts and Others, Elves and Greenskins. A
  delivery is +2 with whoever lives there and -1 with their rival, from -50 to 50. Buildings keep their own people, so the factions can be
  split later. The Factions app shows a bar each, solid to the right, striped to the left, with the word and the number.
- **What standing does**: a garage belongs to whoever lives in its block. Hated it is 60% dearer and 75% slower, trusted at 50 it is 40% cheaper
  and twice as quick, evenly between. The phone gives the nearest garage and the cheapest one: water garages when you are on the jetski or swimming, the others otherwise.
- **Dials** (`Dials`), bottom centre: speed for the bicycle; speed and fuel for the car and jetski; height as well for the hoverbike and
  microlight. The height dial's long hand is metres to 100, the short one hundreds.
- **Saved** at the break: standing, damage and fuel. Not the smoke.
- **Known**: driving into your own parked vehicle is a crash too.

### Traffic (as built, part 1)

Jyve's go 2026-12-27, for ordinary traffic and the time bands. Crashes with damage came later (see the part before), and so did
jammed roads ("News events"). Values in `game/traffic/traffic_settings.tres`.

- **How much**: at most `intCars` (60) near you, less where there are few roads, thinning out over the night by `pckVolume`: all
  at 9 pm, about a third at 1 am, under a tenth from 4 am. Vehicles of all kinds are everywhere, whatever the district.
- **Bands** (`TrafficBand`, a list to add to): street racers and cops 11 pm to 1 am, drunks 2 to 3 am, criminals 3 to 4 am.
  Each has its count, speed, control, twitch and vehicles. Every night each band moves up to 20 game minutes either way.
  Racers overtake, on the wrong side if it is clear, and may run lights. A cop only turns up behind a racer and
  follows its trail with lights flashing; cops never chase you. Drunks weave over the road and brake late. Criminals
  crawl, and jerk about.
- **The roads** (`TrafficGraph`): the streets, avenues and bridges of the nine nearest districts and the highways through them,
  made again on a worker as you cross into another district. Alleys, and the on and off ramps, have no traffic.
- **Driving** (`TrafficDriver`): cars follow a path, not physics. Each looks ahead ten times a second for what is in its way, bends,
  its lane, and the junction: lights, give way, all-way stops, roundabouts. A car only drives into a junction once its turn
  crosses nobody else's. They brake for you, and go round you if you stand in the road.
- **Roundabouts** (Jyve 2026-12-27; tested in Godot in the cloud): cars drive down the middle of one of the ring's two lanes, not
  along the dashed line between them. First exits and about straight on (`TrafficGraph.FLT_RING_FAR`): the outer lane. Further round:
  the inner lane, moving out just before the exit. They pick the matching lane on the way in, and leave into it. Whoever joins gives way to
  both lanes, from further back the longer it takes to get there. The paint and the paths share `CityStreets.FLT_ISLAND` and `FLT_RING_LINE`.
- **One roundabout per spot** (Jyve 2026-12-27; tested in Godot in the cloud): corners of four districts can be a few metres apart, or an
  avenue can cross close to one, and each used to get its own roundabout, over the other. `CityLayout.rings_near` lists every roundabout
  the roads ask for near a district and keeps one where several would cross (`FLT_RING_APART`): one at a district corner first, then the
  bigger. Every district round it gets the same answer, so blocks keep clear of it too. Whatever else meets on its ring is part of it
  and gets no lights; one left out that is further off gets lights.
- **No street on top of a bigger road** (Jyve 2026-12-29; tested in Godot in the cloud): a district's grid knew nothing of an avenue or
  border road running the same way, so a small street could lie half on it, and its cars drove against that road's traffic.
  `CityLayout._lost_streets` finds each stretch of grid street, from one cross street to the next, that lies along on a bigger road
  (`FLT_ALONG`, `FLT_SLANTS`) and leaves it out; the block on its far side grows over the strip, up to the bigger road. The cross streets
  carry on to it as before. Neighbours work out the same answer (`border_stubs`). Not covered: a street that meets a highway's
  frontage road at a narrow angle (e.g. seed 11440 Seattle, x 69 z 736).
- **Buses and big trucks** (Jyve's go 2026-12-27; tested in Godot in the cloud): up to five of each near you at the busiest (`intBuses`,
  `intLorries`), part of the 60 and thinning out with them. They choose arterials, avenues and highways (`Edge.bolWide`); where no wide road goes on
  they take the straightest way out, so now and then one crosses a narrow street. Except round a roundabout, they never turn back the way they came.
  A big truck is a cab and a trailer that follows its pin and cuts corners as a real one does; it takes a tight turn wide. Whoever hits one gets thrown;
  the bus or truck only stops.
- **Bus stops** (`CityBusStops`): about every 320 m on both sides of arterials and avenues, where there is pavement and room, clear of junctions. Each has a lit shelter
  with a BUS sign and a painted bay in the outside lane; about half get a bench. Buses prefer roads with stops, pull in with the indicator on, wait 6 to 12 seconds
  (`vc2StopSeconds`) and pull out when there is room. Traffic behind waits or goes round. A stop on the edge of a district whose neighbour isn't loaded yet is passed by.
- **The traffic lights** now change: 26 seconds for a cycle, from one clock shared by lamps and drivers (`TrafficLights`).
- **Hits** (Jyve 2026-12-27; tested in Godot in the cloud): the nearest 12 are solid. If you and a car meet at more than 2.5 m/s
  (`FLT_HIT`), whoever ran into whom, it counts as any other hit ("How hard a hit is"). A light one nudges you aside and you keep
  control; clipping a corner in passing (`FLT_CLIP`) is a scrape, not a head-on; a car you run into from behind is pushed on and
  drives away. A really hard one (`HitFeel.fltSpinFrom`; Jyve, 2026-12-28) makes both slide and spin, the lighter one more
  (`ARR_WEIGHTS`), and you can't steer until your spin dies away. That car keeps to the width of its road, comes to rest roughly along it, stands with its hazard lights on for
  4 to 7 seconds, then straightens out and drives on. A slower touch only stops the car. On foot you are not thrown: the car stops
  dead. What it does to your vehicle: "Crashes, garages and factions (as built)". In all but the car and bicycle, cars are as tall as they look, so they pass under the
  microlight's wing; a truck doesn't fit. Tuned by the constants at the top of `city_traffic.gd`.
- **Drawing**: one MultiMesh a kind (ten kinds, two surfaces each), a faked pool of light on the road for all and real headlights for
  the nearest four. Your own models: [OWN_MODELS.md](OWN_MODELS.md). Options card, "Traffic": off, fewer, normal.
- **Cost**: in the cloud, about 1.3 ms a frame with 60 cars. Not timed on a real graphics card.
- **Known**: now and then two cars brush each other in a tight junction, and a queue at a busy one can last a light or two. Where two roads
  meet at a very sharp angle a big truck can touch a car waiting at its line, and both stand until they push past or are taken off out of sight.
  A trailer can cut over the kerb on a tight corner, mostly by under 2 m.
  No engine or siren sounds yet.

### News events (as built, part 1)

Jyve's go 2026-12-27; tested in Godot in the cloud. `game/news/`; each kind, with a switch, is a mission in
`game/missions/list/` (mission editor), and the rest of the numbers are in `game/news/news_settings.tres`. Parts 2 and 3 are below.

- **How many**: one or two a night at random (`intLeast`, `intMost`), planned from the night's own seed when the clock starts, never two at once.
  Each kind has its hours, how long it lasts, how far from the pizza place it may be and how often it comes up.
- **You hear about it** about ten game minutes before it starts (a minute or so of real time): a banner at the top with a chime, for six
  seconds; the game runs on. A line under the shift's clock then says what and how far, until it is over.
- **News app** on the phone, its button counting them: a card each with HAPPENING SOON or ON NOW, the times, what it does, what it means for
  you ("1 of your 3 orders is in this area"), and "Show on map".
- **On the maps**: an area has a dashed outline and, once it is on, stripes; jammed roads have bars across; a closed road has an X; a garage without
  fuel has a bar through its badge. Each has its name in words, so nothing hangs on colour.
- **Late match**: half as much traffic again and ten more buses in that part of town, and three more orders than usual, most of them from there and
  with a tip 1.6 times as big.
- **Main roads jammed** (`TrafficJam`): cars bumper to bumper on the main roads of a few districts, three or so abreast each way (`fltJamWide`), with
  1.2 m or more between the rows for a bike. Up to 220 near you (`intJamCars`), put there out of sight. The front one of a row gets away now and then, and the
  rest creep up. Other traffic mostly stays out; the way on the map goes round when you are in the car, and through on anything narrower.
- **Bridge closed**: barriers and a board at both ends, solid, and traffic and the way on the map go round. Only a bridge with
  a way round by road is taken. Few pizza places have one near, so otherwise 40 m of a main road are shut by a burst water main.
- **Fuel shortage**: 2.5 times the price, and four garages in ten are dry. The nearest one that isn't is in the News app.
- **Rival closed**: for a whole shift three more orders wait, and new orders pay a fifth more.
- **Food critic**: one of the waiting orders is marked, at most 900 m away. In time and with the pizza at 85% or better it pays six times its price on top;
  otherwise it is an ordinary order. Its marks and those of the others are saved with the orders.
- With `bolDebugTools` ticked on the World node, the News app has a button to start each kind, and one to end them all.
- A saved game carries on with the same events, less those already over.

### News events (as built, part 2)

- **Police checkpoints**: no warning, only a banner as they go up. Up to four on the main roads in and round a district (`intChecks`), each with an arm for
  either way, a board and a police car. Every car stops at the arm for nine seconds (`fltCheckSeconds`) and queues build up behind it. You do the
  same in the car or the microlight: stop at the arm, wait, and it goes up. Anything narrower fits through the 1.7 m gap at the kerb. The way on the map does not go
  round them. They stand in the longest stretch between two junctions, so they never block one.
- **Subway strike**: no trains run; one you are on ends at its next station. Traffic is a third heavier everywhere and seven more buses run. With the
  subway off on the title (as it is to begin with) only the roads feel it.
- **Illegal street race**: a round of 1.3 to 5 km on the streets near the pizza place, drawn on the maps as a line with arrowheads. Seven racers lap it, by
  the traffic's own rules for street racers (fast, and they run some lights). They keep to the route, other traffic does not.
- **Festival**: in a district and those round it, named for the faction with most buildings there. Busier streets, two more orders than usual,
  double tips, and a delivery there counts double with that faction. Humans hold one only where hardly anyone else lives.
- **Turf dispute**: a rival pair, for the whole shift. Delivering to one costs four times the usual standing with the other. The News app says which.
- **Megacorp lockdown**: in a corporate core district. A row of barriers across every street into it, with a gap at the kerb: no car gets in, a bike does,
  and the way on the map knows the difference. Two more orders than usual, most of them from there, at three times the price.
- `NewsClosure.Kind` tells the three sorts of closed road apart: SHUT (nobody passes), ROW (no cars), CHECK (wait, then pass).

### News events (as built, part 3)

- **Blackout** (`NewsBlackout`): no warning. The windows, signs, neon and traffic lights of one district go out with a stutter, and come back the same
  way. The shaders test each vertex against the district's edges (`power.gdshaderinc`), so nothing is built again and it costs nothing when there is none.
  (Values per object would have been simpler, but the web build only has room for a few hundred.) Dead traffic lights
  are all-way stops to the traffic. Vehicles and all that is underground keep their lights. A material of your own on the buildings stays lit unless its shader includes the file.
- **Flash flood** (`NewsFlood`): no warning, and it brings a downpour unless the title fixed the weather. Up to half a metre of water over the streets of
  a district by the shore, or of any near one if there is no shore within 1.5 km (then the drains get the blame). It rises and runs off over 25 seconds
  and is shallower towards the edge. The traffic does 3.5 m/s in it, your car 5, the bicycle 4, and on foot you wade. The hoverbike glides
  over it at its usual speed. The jetski can be called on foot in it and rides the streets.
- **High winds** (`NewsWind`): about ten game minutes' notice, all over the city. A 9 m/s wind from one side, with gusts up to half as hard again: it carries
  the microlight off its course, tips its wing and throws it up and down. Low between the houses there is about a third of it. The rain slants
  and the wind is heard on the streets. Nothing on the ground is moved.

### The desert (as built)

Jyve's go 2027-01-01 for stage one: driving out there, homesteads, traffic, service stations, news, and a parlor to work from. No enemies yet.

- **Where**: the desert begins at `fltDesertAt` of a region preset. Inland had one to the south from 15 km. Added: Seattle to the north from 20 km, Lake and islands to the
  south from 15.5 km, Sea with lakes to the east from 14 km, Miami to the west from 13 km. Endless has none, so there is no desert shift there.
- **What is there** (`CityDesert`, `CityDesertMesh`): homesteads (house, shed, wind pump, water tank) at the end of dirt tracks, all within 1.8 km of a service
  station; cacti, scrub, rocks, bones and tumbleweeds; twice as many service stations; 3.5 times the traffic a highway would otherwise have at that hour,
  so that there is somebody to overtake; dust behind your wheels on the sand.
- **Service stations** everywhere, not only here, have a workshop: stop in it for repairs, at the garages' prices.
- **Where you start** (`ShiftBases`, the top row of the start screen): City Pizzas or Desert Pizzas. The desert pizza parlor is the diner of the desert service station nearest the
  middle of the map. It opens with one far delivery, "A pizza for the far end of the desert", which somebody phones about once you own a car. It is 15 to 22 km as the crow
  flies and about 25 to 33 km by road: 15 to 20 minutes flat out in the car, with no pizza to get cold and about twice that to do it in. It can run past the
  end of a shift: the clock waits. A break taken at the parlor means the next shift starts there. Sky Pizzas has a place in the enum and is not shown.
- **Orders from there** (`DeliverySettings`, "Desert"): homesteads within 1.9 km and truck stops within 9 km. By bicycle only homesteads; no jetski.
  Jobs and news of the city stay away from a desert shift, and the other way round (`NewsKind.bolDesert`). One job of its own: pump parts for three homesteads.
- **The way there** (`CityLongWay`): the map draws it along the highways and tracks, whatever the distance.
- **News** (2 or 3 a shift while you are out there): a *dust storm* (you see about an eighth as far, half the traffic, not when it rains), a *raider warning* (only a warning: a
  third of the traffic, orders pay half as much again) and *things under the sand* (a long mound runs past you with a rumble and a tremor; it never touches anything).
- **Saved cities**: on the four maps that got a desert, what was plains beyond that distance is desert now. Checked with seed 7: the districts nearer in and the airports are where they were.
- **Later** (no go yet): raiders, one gang for each faction; rams, armour, salvage; weapons; Sky Pizzas; creatures that mind you.

### Things on the streets (as built)

Jyve's go 2026-12-27: clutter, benches by parks, wall boxes, glowing machines and stalls, and "signs that mean something",
all of them swappable for Jyve's own models. In `game/world/street/`; how much of each is in `street_settings.tres`.

- **On the pavement**: bins, hydrants, bollards in rows, newspaper boxes, phone booths, junction cabinets, benches round parks and
  squares and along the water, parked cars half on the kerb, and roadworks with cones, barriers and a sign. **In the road**:
  manhole covers. **In gaps and alleys**: dumpsters, bags, boxes, pallets. **Against walls**: vending machines and food stalls.
  **On walls**: power and phone boxes, pipes, air conditioners, fire escapes, posters. Each district style has its own shares
  (`CityClutter.ARR_SHARES`): the old quarters have the most on the walls, industrial areas the most rubbish, the open districts the least of all. Doors, the pizza place, garages, stairs, ramps, crossings and the mouths of alleys stay clear.
- **Steam** rises where it is heard (`CitySoundSpots`), from a grate or a wall vent, and takes the colour of the lights near it.
- **Signs are worked out from the junction**, never picked at random, except the plain warnings: all-way stop, give way and
  roundabout as the junction is; left only, right only, left or right, no left or right turn, do not enter and one way from
  which roads leave it and may be driven into (`CityRoadSigns.ways_on`); dead end where no road goes on; no passing on some long stretches with
  a double yellow line. Where a district can't know (a corner of three districts, a curved road, a border the
  neighbour draws) there is no turn sign. Where a corner is cut off, the sign stands back until it is on the pavement.
  There is no plain stop sign: the only stops are all-way ones.
- **Checked** against `TrafficGraph`, which is what the traffic drives by: about 1,140 signs in 36 districts, all but 12 agree. Eight of those are give-ways that match
  the painted line, four are left-or-right boards at junctions the graph joins into one.
- **Drawing**: a district's things are lists by 40 m square (`CityCellData.dicStreet`), not nodes. `StreetThings` fills one MultiMesh per kind with those
  near the camera (100 to 220 m by kind), a few kinds a frame, every 12 m you move. They glow without real lights. On the web and phones
  there are half as many, and they are drawn less far (`CityChunk.fltRangeShare`).
- **Solid**: dumpsters, benches, hydrants, bollards, booths, cabinets, machines, stalls and parked cars. Bins, bags, boxes, pallets, newspaper boxes, cones, barriers
  and signs are not: a vehicle sends them flying as rigid bodies, 16 at most at once, and they stay lying where they end up until the district is made again.
- **Cost**, in the cloud: a district takes 13 to 35% longer to make, on the workers. Refilling is 2 to 6 ms spread over about 8 frames.
  In four street views they add 1 to 31 draw calls (on top of about 435 to 560) and 13 to 22% more triangles. Fire escapes are the most of it: up to 1,000 storeys in view, 190 triangles each.
- **Not tested**: frame rate on a real graphics card, and an exported web build (the web's renderer was tried on the desktop, one view).

### Marks on the streets (as built)

Jyve's go 2027-01-01 for decals: skid marks, scorch marks, posters, road stains. Tested in Godot in the cloud, desktop and a web build. `game/decals/`; the numbers are Claude's picks.

- **On the ground** (`CityStains`): drips and patches of oil along the lanes and where cars wait at junctions, tar, cracks and sealed seams, old skid marks, now and then a burnt patch; gum and
  spills on the pavements; oil in the car parks. Industrial areas have the most, homes the least (`ARR_SHARES`). How much: `fltStains` in `street_settings.tres`.
- **On the walls**: rows of two to five pasted posters with torn edges, eight designs, besides the glowing ones there were. How much: `fltPasted`.
- **Your skid marks** (`SkidMarks`): cars, vans, motorbikes and the bicycle leave them whenever the tyres smoke and screech: sliding sideways over 6 m/s, or braking hard over 12. 900 pieces of 0.45 m, then the
  oldest fade away. **Scorches** (`ScorchMarks`): a car you crush burns a black patch into the road, laid over the kerb and pavement as they are. The last 12 stay. Both in `juice_settings.tres`.
- **At night** a mark is a shade paler than the nearly black road, or it could not be seen; on lit ground it is darker.
- **Not Godot's `Decal`**: tried first, in a web build in the cloud without a graphics card. The first one made 10 more shaders in play and froze the page for 5.3 s, and the web's renderer shows at most 8 on one mesh, which
  here is a whole district's road. These are flat pieces a little over the surface, by the shader that browsers already have for smoke and steam: none more to load (157 programs before and after), and none made in play.
- **Cost**: two more draw calls for all stains and posters near you, one for your skid marks, one for each scorch in view. They have dice of their own, so nothing else in a city has moved.
- **Your own pictures**: put them in the same places on `marks.png` and `posters.png`; `tools/decals/make_decals.py` draws the ones there are.
- **Not yet**: skid marks of the traffic, marks on bridges, highways and curved roads (your own skid marks do show there), posters on the peoples' buildings.

### Rain, wet roads and reflections (as built)

Jyve's go 2026-12-26. Values in `game/world/weather_settings.tres`.

- **The night's weather** (`CityWeather`): a night starts with one kind (drizzle 65%, downpour 20%, dry 15%), which
  lasts 40 to 80% of the night; then it is dry, and about one night in eight another kind comes in the early hours. It is
  rolled afresh each session, not from the seed. Frozen times roll a new plan every night's length. "Weather" on the
  title is Showers (the plan above), or fixes one kind: Dry, Drizzle or Rain (a downpour). Snow and
  seasons are for later: a kind more, and a settings resource a season. The names are written once, in `city_weather.gd`,
  and the title, the overlay and the log read them there; the title and the overlay show a translation if there is one.
- **Rain** (`CityRain`, `rain.gdshader`): 14,000 streaks in one mesh in a 40 m box round the camera, moved by the shader
  with no simulation. The box divides the floating origin's 400 m steps, so a shift never shows. Streaks lean into
  the camera's speed. "Detail" sets how many fall.
- **None under cover**: a 40 x 40 map, 1 m a square, of the highest thing over the ground, from rays onto the city's
  collision (about 0.1 ms a physics frame in the cloud). What has no collision, such as awnings and cables, keeps no rain off.
- **Wet roads**: always damp. Puddles grow over a few minutes of rain and shrink more slowly after it, and slopes hold
  fewer. Rings spread within 18 m of the camera. Rain brings the fog nearer (`fltHaze`).
- **Reflections** (options, "Road reflections", Low at first): Low and High mirror the street in the wet (screen-space
  reflections, so only what is on the screen; half size on Low), and nearby signs throw their colour on the road from
  14 or 36 lamps with no shadows. Off has neither.
- A road material of your own that is a shader gets `puddle_amount`, `wet_roughness`, `rain` and `rain_cover`.
- Driving is unchanged: wet roads are no more slippery.

### Distance fog (as built)

Jyve's go 2026-12-26. Values in `game/world/night_environment.tres`, "Fog" (Godot's depth fog), shared with the title.

- **The fade**: clear up to `fog_depth_begin` (800 m), then thicker to `fog_depth_end` (2,000 m), where `fog_density`
  (0.97) leaves the brightest windows as faint points. `fog_depth_curve` (0.5) makes it build early: lit windows
  are so bright that an even fade hardly shows. The city is still built inside it, out to the ring (2,200 m).
- **Colour**: the horizon's, at every time of night, and the sky under the horizon is the same colour, so towers and the
  ground's far edge melt into it. Godot's aerial perspective was tried and dropped: it lags behind the dawn.
- **Higher up** the ring grows, and both distances stretch with it (`CityNight.set_fog`, from `World`).
- **Haze**: rain brings both distances nearer (a full downpour: from about 320 to 1,260 m). At dawn the start moves out, to 1,200 m
  at most, and the end stays, as it hides where the city stops.
- **Cost**: nothing less is drawn (the same draw calls with and without). Not timed on a real graphics card.

### Effects and feel (as built)

Jyve's go 2026-12-28; tested in Godot in the cloud. `game/juice/`, numbers in `juice_settings.tres`. The effects only watch the
rest of the game, through its signals.

- **Hits**: sparks and broken bits where you touch, more the harder it was; on the jetski a splash too. From
  where a crash starts the view shakes, by how hard it was, for up to 0.7 s, 2.2 degrees at most. "Screen shake" in the options: Off, Gentle
  or Normal. Off stops only the shaking. Things knocked over throw a few bits.
- **Jetski**: bobs about 0.1 m up and down when still and skips over the water at speed (`fltBob`, `fltBounce` in its handling).
- **Garages**: glowing drops run from the nearest pump into the tank and stop when it is full. Spanners and sparks go round a
  vehicle being repaired, with a flash when it is done.
- **A delivery**: a card says how it went (PIPING HOT!, JUST IN TIME!, DELIVERED! or DELIVERED LATE), coins fly up from the door
  and the credits count up as they land; a small burst of confetti and one firework, three if the pizza is still at 80% or more. Kept simple (Jyve, 2026-12-28). Late gets the card
  and a lower sound, no fireworks.
- **Pizza steam**: rises off the pizzas you carry. How hot they are (on average) shows in how high and thick the steam is, never in its colour.
  It comes from the part of a model named `Delivery`.
- **Riding**: wheels throw up spray on wet roads (car and bicycle, not under cover); the view widens by up to 11 degrees between 7 and
  42 m/s; a car passed within 1.3 m at 10 m/s or more whooshes, unless you hit it.
- **Web and phones**: 40% of the particles (`QualitySettings.fltEffects`). Everything is made when the world starts, so `CityWarmup`
  gets it ready behind the loading cover. All the bursts, the steam and the spray share three materials (two shaders). Don't make particles or materials in play.

### Web, phones and touch (as built)

Jyve, 2026-12-27: a much shorter view and simpler graphics are fine there. The desktop look stays as it was.

- **Light quality** (`QualitySettings`, values in `game/settings/light_quality.tres`): on by itself in a browser and on phones; the options card's "Picture" row can force it on or off, from the next Start. Districts whose centre is within 800 m, fog from 180 to 600 m, 60 MB of kept districts, two workers, no shadows or screen-space reflections, half the rain and traffic, six sign lamps, and at most 800 lines of 3D picture stretched to the screen.
- **Holding 60 frames a second** (Jyve's go 2026-12-28; `LiveQuality`, after TunnelAway's `WayAutoQuality`): with "Picture" on Automatic, the light quality adjusts itself to the machine while you play.
  - Slow for about three seconds (two if very slow), and it goes a step down: first the 3D picture from 800 to 400 lines, 100 at a time, then traffic from 50 to 20%, rain from 50 to 20%, and how far off small things are drawn from 60 to 35% of their distance. The frame rate, the least and the most are in `light_quality.tres`, "Holding the frame rate" (`intHoldFps` 0 turns it off).
  - On a computer with room to spare it goes above the light picture too (Jyve's go 2026-12-28), in the same order: the 3D picture to 1,400 lines (never more than the window has), then traffic, rain and small things to the desktop's 100%. Phones and tablets stay at the light picture at most. The view, fog, shadows and reflections stay light.
  - Steady for eight seconds, and it tries a step up. If that is too slow it goes back, and waits 30 seconds, then 60, then 120 at most before trying again. If even the last step makes frames no faster, something else holds them back (a browser saving power, say), and the full light picture returns.
  - What is picked in the options stays: "Picture" on Light has fixed values, picking "Traffic" fixes the traffic, and "Detail" the rain and the small things. Picking Automatic again hands both back.
  - It counts only play: not loading, pauses, a hidden tab or single long frames. No step makes a new shader.
  - Each change is a line in the browser's console that starts with `[Timing] Quality`.
- **Colours**: the web can only use Godot's Compatibility renderer, which takes a shader's ALBEDO and EMISSION as sRGB where Forward+ takes them as linear, so everything dark went nearly black. `colour.gdshaderinc` converts, and does nothing on desktop. A new shader that sets linear colours must use it too.
- **Copies with custom data** (`MultiMesh.use_custom_data`) need `use_colors` and a white colour each as well: Godot 4.8's Compatibility renderer makes them black without, which put out every car's lights on the web (Jyve, 2026-12-28; fixed in later versions). `TrafficDraw.make_copies` does it for vehicles.
- **Adding a district**: its meshes are now made on the worker, and its parts go into the scene over several frames, within `fltAddBudgetMs`. It shows once it is whole. This is on desktop too.
- **Never waiting on the main thread**: a browser freezes when it does. The airport search was the long one (`CityAirports.bolNeverWait`: the main thread is told "not known yet" while a worker searches). The console may still show the "Blocking on the main thread" line once: Godot itself takes short locks each frame.
- **Reflections and the mouse**: screen-space reflections are only asked for in Forward+, and the mouse is only captured while the page is in front and nobody is using touch.
- **Touch** (`TouchControls`): comes up when the screen is touched, goes when a key, mouse or pad is used, or fixed on or off in the options. The stick lands wherever the left thumb does; a drag anywhere else looks round. Driving, the stick only steers, with Go, Brake and Boost as buttons; the hoverbike adds Thrust and Slide; in the microlight the stick is the bar, with Engine and Roll. The buttons send input actions, not keys, so rebinding does not matter. The minimap moves to the top left. The full map (M) has no button: the phone's map does its work. It works out each finger's movement from where that finger was: a drag event's own `relative` is wrong on the web with two fingers down (Godot 4.8), which spun the view (Jyve, 2026-12-28).
- **No stutter as play starts** (Jyve's go 2026-12-31), on every platform. Two causes, both measured in Godot in the cloud:
  - The flying craft (39 everyday ones, 10 planes and cargo ships) were put together one after another once play began, tens of milliseconds each on the main thread. `CityLoading` now does it behind the cover (at least one a frame), while the workers make the first districts, so loading takes no longer. With "Traffic" off none are made; turned on later, they are made in play as before. Anything else that is made up on the main thread in many slow steps belongs there too (`arrMakers`).
  - The districts were made at full speed until the whole ring was in. `CityPacer` now holds back from the first moment of play (`CityStreamer.begin_play`), starting with one district at a time and speeding up while frames come on time. In play, two of Godot's worker threads are left free unless `intWorkers` is set (`intPlayTasks`): the physics wait for the same ones. While the game is paused, as when you pick a vehicle, it goes on at full speed.
  - On a machine that misses the target even with one district at a time, frames only count as late when they are worse than that, so the city still fills in.
- **No stutter on the web** (2026-12-27): Godot's Compatibility renderer makes a shader's program the first time a material is drawn, and another for each mix of lamps and headlights that touches it (see "Few shaders"). In play that froze the page for up to a second.
  - `CityWarmup` draws every material once, one a frame, behind the loading cover. The camera sees only that until it is done. It takes the materials from the world's nodes, shown or hidden, so new ones are picked up by themselves if their node is there at the start. Anything made later must be made ready first (`arrFirst`) or listed in the script.
  - The background sounds are streamed; a browser would otherwise unpack each one whole (some 12 MB, 100 to 200 ms) the first time it is heard. The short close-up ones are unpacked behind the cover.
  - The title loads the world's scripts and scene in small pieces behind the menu. Loading them on another thread hangs in a browser.
  - The cover then stays until no frame has stood out for 1.5 seconds, for at most 8 (`LoadingCover.fltSettle`). Desktop does not wait.
- **Few shaders** (Jyve, 2026-12-28; `WebLooks`, `game/web/`): each shader takes a graphics card in a browser half a second or so to prepare, which came to over 90 s on Jyve's machine. Desktop is untouched: all of this is for the Compatibility renderer only.
  - *Shared shaders*: one for the buildings' stone, metal and struts; one for the city's plain surfaces, the far ground and flood water; one for trees and their impostors; one for smoke, spray, foam, steam, fuel drops, marks on the ground and pasted posters. A whole number or a switch on the material says which it is. The ordinary see-through particles of a `StandardMaterial3D` are turned into the last by themselves. The vehicles, the news barriers and the sail all use the same kind of `StandardMaterial3D` (`WebLooks.solid`).
  - *Nothing there is lit that need not be*: foam, spray and steam take the brightness of the sky and the moon or Sun from `CityNight`, but a street lamp no longer lights them.
  - *One mix of lights*: a black lamp and a black spotlight reach everything, so there is always at least one of each and the renderer never needs another mix. They add no light. The most lights on one thing is 9 there (`project.godot`), so no real lamp is pushed out.
  - *Skipped*: Godot 4.8 also prepares four shaders for each new one that it never draws with (fixed in 4.9: godotengine/godot#124566). In a browser `WebLooks.skip_unused` gives it empty ones instead. It is only on for Godot 4.8, and must go when the project moves on. With it on, nothing may use lightmaps on the web.
  - *A new shader or material*: use one of these if it can. If it can't, it works as before and costs one or two more to prepare.
  - Measured in a web build in the cloud, without a graphics card: 31 shaders for drawing instead of 202 while loading, 18 things to prepare instead of 108, 20 s of loading instead of 50, and none made in a minute and a half of flying, walking and driving.
- **Timings** (Jyve, 2026-12-27; `LoadTimings`): lines starting with `[Timing]` in the output, which in a browser is the developer tools' console. Seconds since Start for each loading step, the slowest materials, and the total; then on the web and phones every frame over 100 ms that is also twice the usual one, and a summary of the first minute of play. The steps overlap, so they do not add up to the total.
- **Land survey** (Jyve, 2026-12-28; `LandSurvey`): finding the airports, skyports and golf courses round the start takes seconds, so it is done as seldom as possible.
  - What was found is saved in `user://surveys/`, a few KB for each city, also what is found while riding. A city is known by its seed, its map and every other setting that matters, the scripts in `game/city/` and `game/terrain/`, and Godot's version. Change any of them and it is searched for again. Settings that don't matter are listed in `LandSurvey` (`ARR_OTHER_GROUPS`, `ARR_OTHER_SETTINGS`); a new one counts until it is listed.
  - Every export brings the finished surveys of seed 1, one for every map. `addons/land_surveys` has them made at the start of the export, only the ones that are out of date, in `.godot/surveys/`. If that fails, the export warns and goes on without them.
  - For any other city, the title starts to search once the game's files are loaded and the menu has been left alone for a moment.
  - The search does its slow checks last. It asks only where highways and interchanges lie, not how high (`bolPlan`), and finds out where a station is only if it could matter.
  - What airports are placed by must never ask `CityGen.ground_height`, which asks for airports: use `natural_height`.
  - In a web build in the cloud: 12.8 s before, 2.9 s searching, 0.3 s with the shipped survey, 0.1 s from the second launch.
- **Kept between launches**: the baked trees are saved in `user://`. Prepared shaders are not saved by Godot on the web; whether the browser keeps them is up to it (Chrome does, Firefox does not; Jyve's launches, 2026-12-28), so the materials step runs every time. The land survey is saved too, see above.
- **Exporting**: Thread Support must be on for the web, and the page served with the cross-origin isolation headers. Export presets are not in the repository.

### Sound (as built)

Jyve's go 2026-12-27. Values and sounds in `game/sound/sound_settings.tres`; all sounds are placeholders. No music, and
no sounds of their own for the peoples (Jyve, 2026-12-25).

- **Backgrounds** (`CitySound`): loops that fade into each other: one for each district style, the city's hum, wind (high up,
  mountains, desert), water, crickets out in the country, and birds as dawn comes. Nine spots round the camera decide
  the mix, one looked at every 0.025 s, so a border between districts is a blend. Streets fade with height. Loops that can't be heard are stopped.
- **Rain** follows `CityWeather.rain()`: a light and a heavy loop. Under cover (`CityRain.covered`, the rain's own map) it is
  quieter and muffled; underground there is none.
- **Underground**: more than 2.5 m under the ground the drains' sound, and from about 14 m the subway's, and nothing from above.
- **Close up** (`CitySoundSpots`): at most 3 neon signs, 2 steam vents and 1 nightclub at a time, the nearest ones; a cash
  register, doorbell or door from one of the 4 nearest shops every 4 to 14 s; a siren 300 to 700 m off every 50 to
  170 s. Neon stops when its street's signs go dark at dawn. Steam is by alleys, industrial plots and a few kerbs, where it is seen too
  ("Things on the streets").
- **Volume**: kept low (Jyve, 2026-12-27): `fltCityDb`, -12 dB, turns all of it down at once. Everything goes through the "Effects" slider. Nothing plays behind the loading cover.
- **The placeholders** are made by `tools/sounds/make_sounds.py`. The industrial, corporate and nightclub ones are
  stretched with JyveStretch beforehand and saved as loops, so the game does no stretching while it runs and has no copy of it.
- **Cost**, in the cloud with no graphics: about 0.2 ms for a spot, 0.3 ms four times a second for what is close up.
- **Not yet**: vehicles, footsteps, trains, echo in tunnels.

### M8 subway (as built: lines, tunnels, stations, stairs, entrances, trains)

Written in `game/city/city_subway.gd` (data) and `game/world/city_subway_mesh.gd` (3D), cloud-tested in
Godot 4.8 (map tool and renders under the ground). Differences from section 8:

- **Stations** sit at the district corner (a junction of three border roads) nearest a jittered point of
  each 2 km square. None where one of the three districts has no city, or a border at the corner is on a
  highway route (a station can't sit under one). Id = the square.
- **No stations in water**: a corner is skipped if it, or any point 90 m round it (where entrances and stairs go), is under water (seed 143620 Seattle had entrances standing in the sea).
- **Loops** use a 6 km grid of centres (3 station squares, jittered 20%). A ring takes one station per angular
  bin 3.3 to 3.9 km out (6 to 10 bins), plus the interchange station towards each of the four neighbours (the
  station nearest the middle of the two centres, forced onto both rings). Stations are then dropped from a
  ring until no span has more than `fltSubwayMaxUnderwater` (900 m) under water and no station turns the line
  by more than 115 degrees. A ring left with under three stations is no loop, so water-heavy regions have
  fewer loops (the neighbour may then not share a station with it, which section 8 wanted always). The ring is
  smoothed with a closed Catmull-Rom spline (about 40 m samples). It does not yet follow the arterials, and
  tight bends are not cut straight under blocks. Lines run 20 to 27 km.
- **Depth** (changed from the 20 to 30 m of section 8 to leave the drains alone, agreed with the sewers
  thread): platform floors 34 m down on even loop squares and 48 m on odd (29 and 43 before the 2026-12-23 change) (neighbours always differ, so
  crossing loops never touch). The track follows a low-pass of the lowest ground within about 500 m, so it is
  never shallower than that, and is level through each 140 m platform hall. Concourse ceiling 21 m down,
  floor 26.5 m. Drains stay within 13.5 m of the ground.
- **Entrances**: 2 to 4 per station, a small building on the pavement beside one of the three roads, 48 to 58 m
  from the junction, with a lit door and a sign in the line's colour. The stair runs parallel to the road, at
  least 6 m from its centreline, never across it, down to a level corridor into the concourse. `CitySubway.entrance_shafts(cell)`
  returns the stair footprints for the drains to keep clear of. Entrance sites were not reserved in the layout
  yet, so a building may overlap a lot's edge.
- **Not yet**: a link between the two levels at interchanges (layer-1 platform stairs are skipped when the halls
  run nearly parallel or the run is over 66 m, so some layer-1 stations have no stairs), a separate concourse
  to platform walkway (stairs run from the hub straight to the platform), doors on trains, walking and
  collision for riders (M5), `CitySubwayOverride`, station names on a map, links to the drains, subway lines under walls.
- **Look**: tunnels are drawn from the inside only (two tracks, ledge, lights, a stripe in the line's colour) in the
  "subway" surface on render layer 2, like the drains; fly under the ground with U to see them.
- **Options**: title row "Subway" On/Off, off by default (`GameSettings.bolSubway`), `CitySettings.bolSubway`,
  `fltSubwaySpacing`, `fltSubwayMaxUnderwater`. The map tool draws loops in their colour, stations as white
  squares (bigger at interchanges) and entrances as yellow dots.

**Part 2 (stairs, entrances you can walk into, trains and riding)**

- **Platform stairs**: each station ring has one `CitySubway.Access` (`access_of`, planned lazily): a stair from the
  concourse hub (or a corridor at concourse level) along the loop path down to a hole in the hall roof, sloped
  0.7, 3.6 m wide, 2.5 m steps, with handrails. The hall roof stays closed except a 3.7 m opening over the stair.
- **Entrances**: the building has thin walls, a 3 m by 2.5 m doorway in the end away from the junction, a lit
  ceiling panel and sign. Its stair top is at ground level and a hole is cut in the street sheet, slabs and
  sewer ceiling (`CitySubway.holes_for(cell)` merged into `CitySewer.carve`), so you can walk in.
- **Trains**: pure function of the clock (`CitySubway.train_at`): 4 cars, 14 m/s, 25 s dwell at each station,
  150 s headway, both directions on the two tracks. `game/world/city_trains.gd` builds only trains within 520 m
  of the camera.
- **Riding**: key R (`city_ride`) boards the nearest car within 24 m, freezes the fly camera and carries it in the
  front car (`FlyCamera.bolFrozen`); the HUD shows the line, next stop, seconds and interchanges. R again leaves
  (onto the platform if the train is stopped). Driving it is M5's job; this uses the fly camera only.
- **Fix**: PR 36's merge dropped the `bolSubway` wiring in `world.gd` (the title toggle did nothing); restored.

**Subway fixes (after Jyve's first in-game look, 2026-12-22)**

- Tunnels widen into a hall over 150 m (`Loop.pckFlare`: width, height and track spacing blend together, the same
  distance the floor already blended), so tracks no longer kink at the hall and trains glide in.
- The hub's wall has a doorway exactly as wide as each corridor or stair (with a lintel above), aimed at the
  stair's real direction; before, whole 4.7 m wall sides were left open and the tubes didn't fill them.
- Stair floors and walls are drawn from both sides; the lights in the stair tubes sit 1% below the ceiling (they
  z-fought with it).
- Entrance sites are checked against the real roads, junctions and lots of their district
  (`CitySubway.resolve_entrances`, run in `make_cell`): a site on a road or at a side street's mouth slides along the road
  (up to 100 m) or to the other side; lots under the house and stair are removed.
- Shore districts now cut the stair hole in the land, paving, park band and the water layer too (before, only inland
  districts did, so the sea surface and the grass blocked the stair).
- `CityStreamer._collect` no longer warns "failed to build" for a cell whose finished result had already been added.
- A site is also rejected if its stair would cross a street (first pass; if no spot has that much room, only the house and stair top are kept clear). The drains run under road centrelines, so a stair never cuts a drain. `entrance_shafts` is not used by the sewers (it never was).
- The sewers very likely share the stair-hole fault if their entrances stand in shore districts (same `carve` calls), and
  any tube built from one-sided quads shows gaps from outside; both are worth checking in the sewer fixes.

**Station kinds (2026-12-23, Jyve's second list; PR A, the big interchanges come next)**

- Stations are 5 m lower (ceiling 21, floor 26.5, platforms 34 and 48 m), leaving at least 7.5 m between the concourse roof and the drains (which stay within 13.5 m).
- Each station on a loop gets one of four hall kinds (`CitySubway.Kind`, chosen by a hash, odds 30/25/23/22 %): `ISLAND` (one island platform, one stair; the old station), `ISLAND_ENDS` (the island with a stair at each end), `SIDE` (two side platforms, tracks 3 m from the middle, 4 stairs: one at the middle and one at an end of each platform) and `THREE` (an island plus two side platforms, 5 stairs). Hall width 17/17/21/24 m; platforms per kind are in `ARR_KIND_PLATFORMS`. The kind also decides the tracks' spacing; the tunnel flares into it over the 150 m approach, trains follow.
- Stairs are a list per station (`CitySubway.accesses_of`): each has a direction along the line, a start (a level corridor from the hub runs to it when it starts past the hub), a sideways offset for side platforms (it swings out between 9 and 21 m from the junction) and the platform it lands on. Each stair opens its own hole in the hall roof.
- **Big interchanges (PR B).** A station where two lines meet (`CitySubway.hub_radius`: 22 m instead of 9 m, 24 sides instead of 12) is one big shared concourse, with room to run round and to put props in later. Every stair of both lines opens off it, so the player can walk between the two lines' platforms and between several stairs of one line. Side-platform stairs now swing out from the hub's edge, not from 9 m.
- The deeper line's stairs at an interchange start past the shallower hall's side, as before. Where that would put the landing more than 68 m out (halls nearly parallel), the stair is a **dogleg**: it starts at the hub's edge already 17 m to the side of the shallower hall, goes down until its headroom is under that hall's floor, then swings back to its platform (`Access.fltDogleg`, `fltDogBack`). A stair that would still run past the hall's end is made steeper (up to slope 1). A seed-2026 scan of 200 interchange stations leaves all but one with every stair.
- Hub doorways are now 3 m wide (`FLT_DOOR_HALF` 1.5), narrower than the stair tubes, so the tube's walls hide behind the hub wall and no sliver of void shows beside a doorway.
- Known gaps: the corridors between the two lines' hubs from the original sketch are not separate corridors; the one shared hub does that job. Two corridors leaving the same side of a hub share their first few metres.

**Stairs and landings (2026-12-23, Jyve's third look)**

- No stair starts inside a concourse room. Each line's stairs going one way share a level landing from the hub
  (or, at an interchange, from their own room) to a common head; the landing widens to reach side platforms
  (`CitySubwayMesh._landing`).
- Platform stairs slope 0.5 (0.7 at most), with 3.6 m headroom and side walls up to the hall roof. Stairs may
  land up to 112 m out, so halls reach 116 m each way.
- Platforms are 20% wider; halls are 23/23/28/35.5 m.
- Entrance stairs are steep until 13 m down (under the drains), then run gently to the foot.

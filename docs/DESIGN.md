# BubbleCity design

A procedurally generated cyberpunk city to drive through, built in Godot 4.8. Looming
skyscrapers with gothic buildings in between, cables strung high over the roads, a layout
that mixes ordered grids with big roads cutting across at odd angles, roundabouts and traffic
lights, alleys through the blocks, and a storm drain under it all that you can get down into.

This is a living document. Anything marked **(Q)** is an open question for Jyve (also listed
at the end). Nothing here is code yet.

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
City (master seed, bounds)
 └─ District cell (Voronoi cell, stable id Vector2i)
     ├─ style, grid angle, block size, height profile, POI, overrides
     └─ Block (stable id: cell id + grid coordinate Vector2i)
         ├─ Lots (buildings, plaza, park, sewer access...)
         └─ Alleys (cut through some blocks)
Road graph (arterials, diagonals, streets, alleys) + junctions
Sewer graph (coarse, under the road graph)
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

### 3.3 Roads

Road classes:

| Class | Lanes | Where | Junction control |
| --- | --- | --- | --- |
| Arterial | 2 + 2, median | along chosen district borders (Voronoi edges) | lights or roundabout |
| Diagonal avenue | 2 + 2, median, trees / pillars | a few long straight lines across many districts | lights or roundabout |
| Street | 1 + 1 | each district's own grid, clipped to the district | give way, or lights where it meets an arterial |
| Alley | 1, no pavement | cut through some blocks | none (give way) |

Steps:

1. **Diagonals first.** 2 to 4 long straight lines across the city from the layout seed (or
   placed by hand). They ignore district borders, like Barcelona's Diagonal or the cutting
   roads in picture 1.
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
  plus a pavement.
- Lots are cut **on the district grid**, not the block's outline: a block clipped by a
  diagonal still has square lots, and the leftover triangle at the cut becomes a small
  plaza, a kiosk, a car park, a sewer access or a tree.
- Each lot gets a type from the district's height profile and the block seed: skyscraper,
  mid-rise, gothic, low shop, courtyard, plaza, empty.
- A lot with no tall building, set back from an arterial and close to an alley, is a
  **sewer access candidate** (see 7).

### 3.5 Overrides

Two override resources, both in the same style as `NoiseTerrainCellOverride`:

**`CityCellOverride`** (one per district):

- `cell: Vector2i` (the address)
- any of: `style`, `seed` (re-roll just this cell), `grid_angle_degrees`, `block_size`,
  `height_min` / `height_max`, `skyscraper_chance`, `alley_chance`
- `poi` (a POI type or scene to place here)
- `layout_scene` (a hand-built cell that replaces the generated streets and buildings; the
  generator still connects the border roads to its marked exits)

**`CityBlockOverride`** (one per block):

- `cell: Vector2i` plus `block: Vector2i` (the block's coordinate on its district grid)
- `lot_types` / `building_scene` / `no_tall_buildings` / `sewer_access` / `plaza`

The city settings hold an array of each. A debug overlay (and the map tool) prints every
cell id and block id, so you can see what to type into an override. Block ids stay valid as
long as that district's grid angle and block size don't change.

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
- **Night by default** (Q): fog, wet road shader, neon signs as emissive placeholders.

## 5. Streaming and performance

- The **layout data** (graph, districts, blocks, lots) for the whole city is generated at
  load; it is small and fast.
- **Meshes** are built per chunk (around 200 m) in rings around the player, nearest first,
  behind the SolarPunkGlider-style loading cover for the first ring.
- Distant chunks use merged low-detail boxes; Godot visibility ranges handle the switch.
- Building meshes of a type share materials so they batch; props use `MultiMeshInstance3D`.

## 6. Traffic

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
  lane. If the player hits one it switches to a simple physics body. (Q: consequences.)

## 7. Sewer / storm drain

- A **coarse graph**, built on the district graph, not the street grid: a big trunk drain
  under each arterial and diagonal, branch tunnels into each district, chambers where they
  meet. Depth 8 to 15 m.
- **Open areas**: a few open concrete channels (like an urban flood channel) where a trunk
  comes up to the surface between districts, which you can drive into from ramps.
- **Access points** placed on lots marked as candidates (3.4): back from a main road, near an
  alley, on a lot with no skyscraper. Big ones are ramps (drive in), small ones are stairs
  or grates (on foot, or visual only) (Q).
- **Entrance look** (from Jyve's reference photo): a deep, open concrete trench sunk into the
  city between buildings, about 8 to 12 m deep and as wide as a street, with sheer stained
  concrete walls, safety railings and fencing along the top edge at pavement level, a
  ramp running down one end to the floor, and a large round outfall pipe (about 3 m) in the
  far end wall that is the way into the tunnels. The floor is rough concrete slabs with a
  shallow water channel down the middle. As a placeholder kit piece: `drain_entrance`
  (trench walls, railings, ramp, end wall with pipe mouth, floor with water strip),
  sized to fit one lot or a row of lots, long axis on the district grid.
- Tunnel sections are a small kit (straight, bend, T, cross, chamber, ramp, outfall) placed
  along the graph, with collision.
- Overridable per cell like everything else (`sewer_access`, no tunnels here).

## 8. Points of interest

- POI types (first pass): market hall, cathedral, corporate plaza, rooftop pad, garage /
  workshop, sewer entrance, viewpoint.
- Placed by override, or by chance per district style (each style has a list), never two of
  a kind too close together.
- A POI reserves whole lots or the whole block, and can ask for a junction type next to it
  (a roundabout in front of the cathedral).
- Shown on the map and with a holo marker. What you *do* at one depends on gameplay (Q).

## 9. Reuse from the other repos

- **SolarPunkGlider**: title scene, title menu, options, pause menu, loading cover, `Ui`
  theme helpers, `GameSettings` (seed, options, saving to `user://settings.cfg`), music,
  touch controls; the placeholder building helpers and the `FarmProps` slot pattern; the
  cell override pattern; the `tools/` scripts for screenshots and a top-down map
  (`valley_map.gd` becomes `city_map.gd`).
- **VehicleControllers**: there is no car controller yet. The closest are `TankController`
  (ground driving with `cbGroundHeight` or rays, its own chase camera, inputs added to the
  InputMap, AI driving through overrides) and `HoverBikeController` (fits cyberpunk). The
  plan is a new `CarController` in VehicleControllers, written in the tank's style and
  conventions, then copied in here (Q).
- **Coding rules**: explicit types on every declaration, `var fltSpeed: float = 0.0`, never
  `:=`. SolarPunkGlider's code mostly uses `:=`, so anything copied from it is converted as
  it comes in. Whether to use VehicleControllers' type-prefix names (`flt`, `bol`, `vc3`,
  `nod`...) is open (Q).

## 10. Milestones

Each milestone is one or more PRs, and ends with something Jyve can run and look at.
No builds are run without Jyve's OK.

| # | Milestone | Done when |
| --- | --- | --- |
| M0 | **Project skeleton**: Godot 4.8 project, folders, title / options / pause / loading cover adapted from SolarPunkGlider, empty world with a free-fly camera, city settings resource with the master seed | Play shows the title, Drive opens an empty ground plane |
| M1 | **Layout data and map tool**: jittered-grid Voronoi districts with ids, styles, diagonals, arterials, district grids, junction merge and types, blocks, alleys, lots, both override resources; a tool that draws the layout to a PNG with ids | Same seed gives the same map; an override changes only its own cell; the map shows grids, diagonals, roundabouts and alleys like the references |
| M2 | **Roads in 3D**: road, pavement and kerb meshes, junction polygons, chamfered corners, roundabouts, lane markings, collision; chunked building around the camera | Fly over a full city of roads with no gaps or overlaps at junctions |
| M3 | **Buildings and cables**: `CityPlaceholders` and `CityProps`, lot types by district style and height profile, window shader, cables over roads, distance LOD | The skyline reads as cyberpunk towers with a gothic quarter, at a steady frame rate |
| M4 | **Driving**: `CarController` (or hoverbike) with chase camera, keys / pad / touch, a minimap and full map | Drive anywhere on the roads, smoothly, round roundabouts and down alleys |
| M5 | **Traffic**: lane graph, lights from the clock with visible signal heads, roundabout give-way, short looping cars near the player, spawn / despawn | Light traffic that behaves at lights and roundabouts, appearing only around you |
| M6 | **Points of interest**: POI types, placement by style and override, reserved lots, markers on the map | A handful of landmark placeholders, findable from the map |
| M7 | **Sewer**: coarse drain graph, tunnel kit, open channels, access ramps and grates on candidate lots, surface-to-tunnel transitions | Drive (or walk) down a ramp into the drains and out somewhere else |
| M8 | **Atmosphere**: night lighting, fog, wet roads, neon, steam from grates, city sound | It looks and sounds like the place |
| M9 | **Gameplay layer** (depends on answers below), polish, performance pass, export targets | |

M1 is the one to get right: everything else reads its data, and the PNG map lets the layout
be tuned quickly without building any 3D.

## 11. Suggestions

- **Chamfered corners for the Eixample style.** Cheap to make and instantly recognisable,
  and they give traffic and the camera room at corners.
- **Stable ids from the jittered grid**, not from Voronoi order, so overrides never break
  when the seed's other cells change.
- **Per-system sub-seeds**, so restyling buildings doesn't move roads or sewers.
- **Lights from the clock**, so there's nothing to simulate off-screen.
- **The PNG map tool early**, to tune the layout in seconds.
- **The sewer as shortcuts**: if the drains connect districts more directly than the
  roads, they become worth using (escapes, short cuts, hidden POIs).
- **Later**: elevated roads or a monorail on pillars over the diagonals, for vertical
  layering that suits the cyberpunk look; rooftop routes for the hoverbike.

## 12. Open questions

1. **What does the player do?** Free roam and explore, courier / delivery runs, chases,
   races, finding hidden places? This decides what POIs and the sewer are for.
2. **Which vehicle?** A new car controller, the hoverbike, both, and is there on foot?
3. **How big a city?** A fixed size (say 2 x 2 km to start), or endless in every direction?
4. **Traffic consequences**: can you crash into cars, is there damage, police, pedestrians?
5. **Sewer**: driven through, walked, or both? Should trunk drains be car-sized?
6. **Time and weather**: always night and rain, or a time-of-day choice like SolarPunkGlider?
7. **Coding style**: does "explicit declaration" mean `var x: float = 0.0` and never `:=`?
   Use the VehicleControllers type prefixes (`flt`, `bol`, `vc3`...) too?
8. **Platforms**: desktop only, or web and touch as with SolarPunkGlider?
9. **Hand-made cells**: will you build some districts by hand (`layout_scene`), or only tweak
   parameters?

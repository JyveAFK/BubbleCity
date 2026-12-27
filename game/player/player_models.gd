class_name PlayerModels
extends RefCounted
## Placeholder models, made in code, for the player and the vehicles (M5). All face -Z. The
## car's, bicycle's and person's origins are on the ground; the hoverbike's is its middle, and the
## jetski's its middle at the waterline.
## The names matter: CarController spins and steers nodes with "wheel" in their names,
## WalkController swings the limbs, and CityPlayer shows "Rider" only while someone is on.
## Each vehicle carries a "Headlight" (SpotLight3D). Swap in your own by CityPlayer's slots.

const COL_JACKET: Color = Color(0.85, 0.2, 0.15)
const COL_TROUSERS: Color = Color(0.12, 0.13, 0.2)
const COL_SKIN: Color = Color(0.72, 0.52, 0.4)
const COL_CAP: Color = Color(0.95, 0.75, 0.15)
const COL_DARK: Color = Color(0.06, 0.06, 0.07)
const COL_METAL: Color = Color(0.5, 0.52, 0.56)
const COL_CAR: Color = Color(0.75, 0.12, 0.1)
const COL_BIKE: Color = Color(0.1, 0.55, 0.6)
const COL_HOVER: Color = Color(0.22, 0.2, 0.32)
const COL_JETSKI: Color = Color(0.92, 0.9, 0.84)
const COL_GLASS: Color = Color(0.05, 0.08, 0.11)
const COL_HEADLIGHT: Color = Color(1.0, 0.95, 0.82)
const COL_TAIL: Color = Color(1.0, 0.08, 0.05)
const COL_GLOW: Color = Color(0.2, 0.85, 1.0)


static func person() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Person"
	_box(nodRoot, "Body", Vector3(0.0, 1.17, 0.0), Vector3(0.44, 0.62, 0.26), COL_JACKET)
	_box(nodRoot, "Head", Vector3(0.0, 1.62, 0.0), Vector3(0.22, 0.26, 0.24), COL_SKIN)
	_box(nodRoot, "Cap", Vector3(0.0, 1.77, -0.04), Vector3(0.25, 0.08, 0.34), COL_CAP)
	for fltSide: float in [-1.0, 1.0]:
		var strSide: String = "L" if fltSide < 0.0 else "R"
		_limb(nodRoot, "Leg" + strSide, Vector3(fltSide * 0.11, 0.88, 0.0), Vector3(0.17, 0.88, 0.2), COL_TROUSERS)
		_limb(nodRoot, "Arm" + strSide, Vector3(fltSide * 0.29, 1.45, 0.0), Vector3(0.12, 0.62, 0.15), COL_JACKET.darkened(0.15))
	return nodRoot


static func bicycle() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Bicycle"
	for fltZ: float in [-0.52, 0.52]:
		_wheel(nodRoot, "WheelFront" if fltZ < 0.0 else "WheelBack", Vector3(0.0, 0.34, fltZ), 0.34, 0.05)
	_bar(nodRoot, Vector3(0.0, 0.34, 0.52), Vector3(0.0, 0.82, 0.2), 0.04, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.34, 0.52), Vector3(0.0, 0.32, 0.08), 0.04, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.32, 0.08), Vector3(0.0, 0.88, 0.22), 0.045, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.32, 0.08), Vector3(0.0, 0.8, -0.34), 0.045, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.8, 0.2), Vector3(0.0, 0.84, -0.34), 0.045, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.34, -0.52), Vector3(0.0, 1.0, -0.32), 0.04, COL_METAL)
	_box(nodRoot, "Bars", Vector3(0.0, 1.02, -0.34), Vector3(0.56, 0.04, 0.04), COL_DARK)
	_box(nodRoot, "Saddle", Vector3(0.0, 0.93, 0.24), Vector3(0.16, 0.06, 0.26), COL_DARK)
	# The pizza box on the rack.
	_box(nodRoot, "Delivery", Vector3(0.0, 0.98, 0.62), Vector3(0.44, 0.34, 0.44), COL_JACKET)
	_rider(nodRoot, Vector3(0.0, 0.96, 0.2), Vector3(0.26, 1.02, -0.32), 0.34)
	_headlight(nodRoot, Vector3(0.0, 0.92, -0.48), 32.0, 3.0, 30.0)
	_box(nodRoot, "Tail", Vector3(0.0, 0.76, 0.85), Vector3(0.07, 0.05, 0.03), COL_TAIL, 3.0)
	return nodRoot


static func hoverbike() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Hoverbike"
	_box(nodRoot, "Hull", Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.42, 2.1), COL_HOVER)
	_box(nodRoot, "Nose", Vector3(0.0, 0.12, -0.92), Vector3(0.52, 0.34, 0.5), COL_HOVER.lightened(0.2))
	_box(nodRoot, "Seat", Vector3(0.0, 0.26, 0.35), Vector3(0.34, 0.12, 0.9), COL_DARK)
	_box(nodRoot, "Bars", Vector3(0.0, 0.5, -0.5), Vector3(0.7, 0.05, 0.05), COL_METAL)
	for fltZ: float in [-0.75, 0.75]:
		_box(nodRoot, "Pad", Vector3(0.0, -0.26, fltZ), Vector3(0.72, 0.12, 0.55), COL_METAL.darkened(0.4))
		_box(nodRoot, "Glow", Vector3(0.0, -0.33, fltZ), Vector3(0.6, 0.03, 0.44), COL_GLOW, 3.0)
	_rider(nodRoot, Vector3(0.0, 0.32, 0.3), Vector3(0.3, 0.52, -0.46), -0.18)
	_headlight(nodRoot, Vector3(0.0, 0.14, -1.2), 70.0, 6.0, 32.0)
	_box(nodRoot, "Tail", Vector3(0.0, 0.08, 1.06), Vector3(0.34, 0.06, 0.03), COL_TAIL, 3.0)
	return nodRoot


static func jetski() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Jetski"
	_box(nodRoot, "Hull", Vector3(0.0, 0.02, 0.2), Vector3(0.96, 0.34, 2.3), COL_DARK)
	_box(nodRoot, "Deck", Vector3(0.0, 0.26, 0.2), Vector3(0.86, 0.18, 2.24), COL_JETSKI)
	# The bow: narrower and tipped up.
	for fltSide: float in [-1.0, 1.0]:
		var nodCheek: MeshInstance3D = _box(nodRoot, "Bow", Vector3(fltSide * 0.2, 0.2, -1.12), Vector3(0.42, 0.34, 0.95), COL_JETSKI)
		nodCheek.rotation = Vector3(0.2, fltSide * 0.3, 0.0)
	var nodHood: MeshInstance3D = _box(nodRoot, "Hood", Vector3(0.0, 0.5, -0.62), Vector3(0.52, 0.34, 0.9), COL_JACKET)
	nodHood.rotation = Vector3(-0.35, 0.0, 0.0)
	_box(nodRoot, "Seat", Vector3(0.0, 0.5, 0.45), Vector3(0.36, 0.34, 1.25), COL_DARK)
	_box(nodRoot, "Bars", Vector3(0.0, 0.86, -0.38), Vector3(0.72, 0.05, 0.05), COL_METAL)
	_bar(nodRoot, Vector3(0.0, 0.6, -0.55), Vector3(0.0, 0.86, -0.38), 0.08, COL_METAL)
	# The pizza box behind the seat.
	_box(nodRoot, "Delivery", Vector3(0.0, 0.54, 1.18), Vector3(0.46, 0.36, 0.42), COL_JACKET)
	for fltX: float in [-0.485, 0.485]:
		_box(nodRoot, "Glow", Vector3(fltX, 0.17, 0.2), Vector3(0.02, 0.05, 2.1), COL_GLOW, 3.0)
	_rider(nodRoot, Vector3(0.0, 0.74, 0.35), Vector3(0.31, 0.88, -0.36), 0.36)
	_headlight(nodRoot, Vector3(0.0, 0.5, -1.35), 60.0, 6.0, 34.0)
	_box(nodRoot, "Lamp", Vector3(0.0, 0.46, -1.1), Vector3(0.3, 0.08, 0.1), COL_HEADLIGHT, 4.0)
	_box(nodRoot, "Tail", Vector3(0.0, 0.27, 1.33), Vector3(0.4, 0.06, 0.03), COL_TAIL, 3.0)
	return nodRoot


static func car() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Car"
	_box(nodRoot, "Hull", Vector3(0.0, 0.58, 0.0), Vector3(1.8, 0.52, 4.2), COL_CAR)
	_box(nodRoot, "Cabin", Vector3(0.0, 1.05, 0.25), Vector3(1.5, 0.5, 2.0), COL_GLASS)
	_box(nodRoot, "Roof", Vector3(0.0, 1.33, 0.3), Vector3(1.46, 0.07, 1.7), COL_CAR)
	# The sign on the roof.
	_box(nodRoot, "Sign", Vector3(0.0, 1.52, 0.3), Vector3(0.8, 0.28, 0.24), COL_CAP, 1.5)
	for fltX: float in [-0.84, 0.84]:
		for fltZ: float in [-1.35, 1.35]:
			_wheel(nodRoot, "Wheel%s%s" % ["Front" if fltZ < 0.0 else "Back", "L" if fltX < 0.0 else "R"], Vector3(fltX, 0.35, fltZ), 0.35, 0.24)
		_box(nodRoot, "Lamp", Vector3(fltX * 0.75, 0.66, -2.11), Vector3(0.34, 0.14, 0.04), COL_HEADLIGHT, 4.0)
		_box(nodRoot, "Tail", Vector3(fltX * 0.75, 0.68, 2.11), Vector3(0.36, 0.12, 0.04), COL_TAIL, 3.0)
	_headlight(nodRoot, Vector3(0.0, 0.75, -2.2), 75.0, 7.0, 34.0)
	return nodRoot


# ---------------------------------------------------------------- parts

static func _material(colIn: Color, fltGlow: float) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colIn
	matOut.roughness = 0.6
	if fltGlow > 0.0:
		matOut.emission_enabled = true
		matOut.emission = colIn
		matOut.emission_energy_multiplier = fltGlow
	return matOut


static func _box(nodParent: Node3D, strName: String, vc3At: Vector3, vc3Size: Vector3, colIn: Color, fltGlow: float = 0.0) -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = _material(colIn, fltGlow)
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.name = strName
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodParent.add_child(nodBox)
	return nodBox


## A box hanging from vc3Top, on a pivot there (so it swings from the hip or shoulder).
static func _limb(nodParent: Node3D, strName: String, vc3Top: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	var nodPivot: Node3D = Node3D.new()
	nodPivot.name = strName
	nodPivot.position = vc3Top
	nodParent.add_child(nodPivot)
	_box(nodPivot, "Mesh", Vector3(0.0, -vc3Size.y * 0.5, 0.0), vc3Size, colIn)


## A square bar between two points.
static func _bar(nodParent: Node3D, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color) -> void:
	var nodBar: MeshInstance3D = _box(nodParent, "Bar", (vc3A + vc3B) * 0.5, Vector3(fltThick, fltThick, vc3A.distance_to(vc3B)), colIn)
	var vc3Way: Vector3 = (vc3B - vc3A).normalized()
	nodBar.basis = Basis.looking_at(vc3Way, Vector3.RIGHT if absf(vc3Way.y) > 0.99 else Vector3.UP)


## A tyre with a hub and spokes, so it can be seen turning, on an axle along x.
static func _wheel(nodParent: Node3D, strName: String, vc3At: Vector3, fltRadius: float, fltWidth: float) -> void:
	var nodWheel: Node3D = Node3D.new()
	nodWheel.name = strName
	nodWheel.position = vc3At
	nodParent.add_child(nodWheel)
	var mshTyre: TorusMesh = TorusMesh.new()
	mshTyre.outer_radius = fltRadius
	mshTyre.inner_radius = maxf(fltRadius - maxf(fltWidth, 0.06), 0.05)
	mshTyre.rings = 24
	mshTyre.ring_segments = 8
	mshTyre.material = _material(COL_DARK, 0.0)
	var nodTyre: MeshInstance3D = MeshInstance3D.new()
	nodTyre.name = "Tyre"
	nodTyre.mesh = mshTyre
	nodTyre.rotation = Vector3(0.0, 0.0, PI * 0.5)
	nodWheel.add_child(nodTyre)
	for intI: int in range(3):
		var nodSpoke: MeshInstance3D = _box(nodWheel, "Spoke", Vector3.ZERO, Vector3(fltWidth * 0.5, fltRadius * 1.7, 0.04), COL_METAL)
		nodSpoke.rotation = Vector3(PI * float(intI) / 3.0, 0.0, 0.0)


## A sitting rider: hips at vc3Seat, hands at vc3Hand (mirrored), feet at height fltFootY.
static func _rider(nodParent: Node3D, vc3Seat: Vector3, vc3Hand: Vector3, fltFootY: float) -> void:
	var nodRider: Node3D = Node3D.new()
	nodRider.name = "Rider"
	nodRider.visible = false
	nodParent.add_child(nodRider)
	var vc3Neck: Vector3 = vc3Seat + Vector3(0.0, 0.58, -0.2)
	_bar(nodRider, vc3Seat, vc3Neck, 0.3, COL_JACKET)
	_box(nodRider, "Head", vc3Neck + Vector3(0.0, 0.2, -0.04), Vector3(0.22, 0.26, 0.24), COL_SKIN)
	_box(nodRider, "Cap", vc3Neck + Vector3(0.0, 0.35, -0.08), Vector3(0.25, 0.08, 0.34), COL_CAP)
	for fltSide: float in [-1.0, 1.0]:
		var vc3Side: Vector3 = Vector3(fltSide, 1.0, 1.0)
		_bar(nodRider, vc3Neck + Vector3(fltSide * 0.2, -0.06, 0.0), vc3Hand * vc3Side, 0.1, COL_JACKET.darkened(0.15))
		var vc3Knee: Vector3 = vc3Seat + Vector3(fltSide * 0.17, -0.12, -0.42)
		_bar(nodRider, vc3Seat + Vector3(fltSide * 0.1, 0.0, 0.0), vc3Knee, 0.15, COL_TROUSERS)
		_bar(nodRider, vc3Knee, Vector3(fltSide * 0.17, fltFootY, vc3Seat.z - 0.2), 0.12, COL_TROUSERS)


static func _headlight(nodParent: Node3D, vc3At: Vector3, fltRange: float, fltEnergy: float, fltAngle: float) -> void:
	var nodLight: SpotLight3D = SpotLight3D.new()
	nodLight.name = "Headlight"
	nodLight.position = vc3At
	nodLight.rotation = Vector3(deg_to_rad(-5.0), 0.0, 0.0)
	nodLight.spot_range = fltRange
	nodLight.spot_angle = fltAngle
	nodLight.light_energy = fltEnergy
	nodLight.light_color = COL_HEADLIGHT
	nodLight.shadow_enabled = false
	nodLight.visible = false
	nodParent.add_child(nodLight)

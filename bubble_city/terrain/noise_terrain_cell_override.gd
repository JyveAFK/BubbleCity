class_name NoiseTerrainCellOverride
extends Resource
## Drops hand-made terrain into one cell of the world (from NoisyTerrain, converted to the
## project's coding rules). The texture is read as a height map (red channel, black = low,
## white = high). It can be a NoiseTexture2D with its own unique noise, or any painted image.

enum Mode {
	REPLACE, ## The cell's height comes from the texture alone.
	ADD, ## The texture is added on top of the normal noise terrain.
}

## Which cell to replace, counted in whole cells (NoiseTerrainSettings.fltCellSize) from the world origin.
@export var vc2Cell: Vector2i = Vector2i.ZERO
## Height map for the cell.
@export var texHeightMap: Texture2D
@export var intMode: Mode = Mode.REPLACE
## Height in metres of a black pixel.
@export var fltBaseHeight: float = 0.0
## Metres between a black pixel and a white pixel.
@export var fltHeightScale: float = 600.0
## Fraction of the cell (0 to 0.5) used to blend back into the surrounding terrain, so there is no seam.
@export_range(0.02, 0.5) var fltBlendMargin: float = 0.2

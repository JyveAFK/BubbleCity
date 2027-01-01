shader_type spatial;
// The web and phones only (WebLooks): the buildings' stone, metal and struts in one shader, as each shader more takes
// seconds to prepare in a browser. The look is in building.gdshaderinc, and your textures stay in the three materials.
#define BUILDING_WEB
#define BUILDING_STONE
#include "res://bubble_city/world/building.gdshaderinc"

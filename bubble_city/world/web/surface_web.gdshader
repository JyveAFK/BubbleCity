shader_type spatial;
// The web and phones only (WebLooks): the city's plain surfaces, the far ground and the flood water in one shader, as
// each shader more takes seconds to prepare in a browser. What each looks like is in its own include.
#define SURFACE_WEB
#include "res://bubble_city/world/blockout.gdshaderinc"

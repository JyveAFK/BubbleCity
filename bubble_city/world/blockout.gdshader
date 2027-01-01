shader_type spatial;
// The M1 blockout's one material: vertex colours, wet and shiny on the flat parts, with the
// vertex colour's alpha used as how much it glows (not transparency), and lit window bands
// on building walls (UV.x 1 marks a wall, UV.y is the share of windows lit). UV.x -1 marks
// natural ground (hills, mountains, fields), which is rough instead of wet. UV.x 4 to 9 is a traffic
// light's lamp (TrafficLights.lamp_uv): 4 to 6 red, amber, green with two groups taking turns, 7 to 9
// with three; UV.y is when in the cycle its turn starts.
// Windows are worked out from world position. The floating origin always moves by whole
// multiples of 400 m, and the pattern repeats every 400 m along a wall, so windows never jump
// when the world shifts.
// The code is in blockout.gdshaderinc, shared with the web's surface_web.gdshader.

#include "res://bubble_city/world/blockout.gdshaderinc"

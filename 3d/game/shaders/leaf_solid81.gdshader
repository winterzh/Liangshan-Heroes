shader_type spatial;
// Exactly the field wind and shading. Only batches known not to need any
// cutouts may use the opaque depth path. See tree_depth81.gd.
#define TREE_SOLID81
#include "res://shaders/woodland81.gdshaderinc"
#include "res://shaders/leaf_surface.gdshaderinc"

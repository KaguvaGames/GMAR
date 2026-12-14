/// The front camera: a mask over every face, and on iOS what the face does (blend shapes).
vertex_format_begin();
vertex_format_add_position_3d();
vertex_format_add_normal();
vertex_format_add_texcoord();
format = vertex_format_end();
mesh_data = -1;
shapes = ["jawOpen", "eyeBlinkLeft", "eyeBlinkRight", "mouthSmileLeft", "browInnerUp"];
on_event = function(_e) {};
obj_ar_app.start(id, ArMode.Face, { depth_near: 0.05, depth_far: 5 });

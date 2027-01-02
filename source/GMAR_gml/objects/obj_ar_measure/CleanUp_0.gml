obj_ar_app.stop();
vertex_delete_buffer(tape);
vertex_delete_buffer(ring);
if (surface_exists(face)) surface_free(face);
stage.clean();

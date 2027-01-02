if (!stage.begin_view()) exit;
demo_3d_begin();
stage.things();
stage.bend(spine, up, 1, size);
stage.put("body");
stage.hinge(-mouth, -0.012, 0.086, size);
stage.put("jaw");
var _a = degtorad(dsin(beat * 57.3) * 44 * flap + 12), _o = degtorad(dsin(beat * 57.3 - 75) * 46 * flap - 8);
for (var _s = -1; _s <= 1; _s += 2)
{
    stage.hinge(0, 0, 0, size);
    stage.wing(_a * (1 - 0.7 * narrow), _o * (1 - 0.7 * narrow), lerp(0.10 + 0.14 * (1 - flap) + 0.10 * max(0, -dcos(beat * 57.3)) * flap, 0.92, narrow), _s);
    stage.put("wing");
}
stage.things_end();
glow.draw(stage);
demo_3d_end();

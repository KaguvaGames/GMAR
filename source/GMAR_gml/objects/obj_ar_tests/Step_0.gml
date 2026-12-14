if (done) exit;
if (step_index >= array_length(steps))
{
    done = true;
    log("RESULT " + string(passed) + " passed, " + string(failed) + " failed, " + string(skipped) + " skipped in "
        + string_format((current_time - started_at) / 1000, 1, 1) + " s");
    if (AR_AUTOTEST && desktop) obj_ar_app.tour = true;
    exit;
}
var _finished = steps[step_index]();
step_frames++;
if (_finished)
{
    step_index++;
    step_frames = 0;
    step_state = {};
}

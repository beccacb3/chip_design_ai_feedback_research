### Requirement Group `[REQ_LINE_PREP]`
Requirement: In line_prep_state, the module must determine the major axis of the line. If the
absolute x difference is greater than the absolute y difference, the major axis is
X (x_major_o = 1) and delta_major/delta_minor are set to xdiff/ydiff. Otherwise,
the major axis is Y (x_major_o = 0) and delta_major/delta_minor are set to
ydiff/xdiff. The module then transitions to line_state.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_LINE_PREP.sv:56: error: Unable to bind wire/reg/memory `line_prep_state' in `tb_REQ_LINE_PREP'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_LINE_PREP.sv:63: error: Unable to bind wire/reg/memory `line_prep_state' in `tb_REQ_LINE_PREP'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_LINE_PREP.sv:70: error: Unable to bind wire/reg/memory `line_prep_state' in `tb_REQ_LINE_PREP'
3 error(s) during elaboration.

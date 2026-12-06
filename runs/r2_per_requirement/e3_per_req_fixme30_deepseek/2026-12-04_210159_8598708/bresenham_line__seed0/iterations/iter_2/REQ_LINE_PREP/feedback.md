### Requirement Group `[REQ_LINE_PREP]`
Requirement: In line_prep_state, the module must determine the major axis of the line. If the
absolute x difference is greater than the absolute y difference, the major axis is
X (x_major_o = 1) and delta_major/delta_minor are set to xdiff/ydiff. Otherwise,
the major axis is Y (x_major_o = 0) and delta_major/delta_minor are set to
ydiff/xdiff. The module then transitions to line_state.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:199: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:199: error: Syntax error in task arguments.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:204: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:204: error: Syntax error in task arguments.

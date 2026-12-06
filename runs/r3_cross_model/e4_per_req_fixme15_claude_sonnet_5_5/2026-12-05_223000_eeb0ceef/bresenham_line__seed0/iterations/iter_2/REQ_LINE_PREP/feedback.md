### Requirement Group `[REQ_LINE_PREP]`
Requirement: In line_prep_state, the module must determine the major axis of the line. If the
absolute x difference is greater than the absolute y difference, the major axis is
X (x_major_o = 1) and delta_major/delta_minor are set to xdiff/ydiff. Otherwise,
the major axis is Y (x_major_o = 0) and delta_major/delta_minor are set to
ydiff/xdiff. The module then transitions to line_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:71: FAIL: [REQ_LINE_PREP] first major_o 5 expected 0 for (0,5)-(5,0)
       Time: 2776000 Scope: tb_REQ_LINE_PREP.run

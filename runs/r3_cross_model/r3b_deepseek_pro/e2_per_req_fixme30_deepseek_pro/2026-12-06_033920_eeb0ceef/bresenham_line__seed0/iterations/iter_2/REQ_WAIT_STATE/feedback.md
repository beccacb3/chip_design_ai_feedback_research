### Requirement Group `[REQ_WAIT_STATE]`
Requirement: In wait_state, the module must remain idle until draw_line_i is asserted. When
draw_line_i is asserted, the module must transition to line_prep_state, set busy_o
high, clear valid_o, and clear previously_outside_screen. It must also capture the
endpoint coordinates, reordering them so that the leftmost (or bottommost) point is
stored as the left pixel and the other as the right pixel, and compute the absolute
x and y differences and the minor slope direction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Testing REQ_WAIT_STATE ===
Testing scenario: draw_started
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_WAIT_STATE.sv:133: FAIL: [REQ_WAIT_STATE] draw_started: busy_o should be 1 after draw_line_i, got 0
       Time: 55000 Scope: tb_REQ_WAIT_STATE.test_scenario

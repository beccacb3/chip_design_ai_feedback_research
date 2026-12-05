### Requirement Group `[REQ_WAIT_STATE]`
Requirement: In wait_state, the module must remain idle until draw_line_i is asserted. When
draw_line_i is asserted, the module must transition to line_prep_state, set busy_o
high, clear valid_o, and clear previously_outside_screen. It must also capture the
endpoint coordinates, reordering them so that the leftmost (or bottommost) point is
stored as the left pixel and the other as the right pixel, and compute the absolute
x and y differences and the minor slope direction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_WAIT_STATE.sv:50: FAIL: [REQ_WAIT_STATE] first major wrong got 8 exp 1 (6,8)->(6,1)
       Time: 1200000 Scope: tb_REQ_WAIT_STATE.run

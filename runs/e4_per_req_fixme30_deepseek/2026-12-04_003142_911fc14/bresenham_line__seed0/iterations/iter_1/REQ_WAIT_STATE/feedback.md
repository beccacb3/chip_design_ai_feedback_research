### Requirement Group `[REQ_WAIT_STATE]`
Requirement: In wait_state, the module must remain idle until draw_line_i is asserted. When
draw_line_i is asserted, the module must transition to line_prep_state, set busy_o
high, clear valid_o, and clear previously_outside_screen. It must also capture the
endpoint coordinates, reordering them so that the leftmost (or bottommost) point is
stored as the left pixel and the other as the right pixel, and compute the absolute
x and y differences and the minor slope direction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: draw_started
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:137: FAIL: [REQ_WAIT_STATE] x_major_o mismatch: expected 1, got 0
       Time: 36000 Scope: tb_REQ_WAIT_STATE.check_line_prep

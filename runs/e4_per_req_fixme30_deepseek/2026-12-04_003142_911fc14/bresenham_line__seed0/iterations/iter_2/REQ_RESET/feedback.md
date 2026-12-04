### Requirement Group `[REQ_RESET]`
Requirement: When rst_i is asserted, the module must reset all internal state and outputs to their
default values. This includes clearing the FSM state to wait_state, clearing all
line-drawing registers, and deasserting busy_o, valid_o, and x_major_o.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:56: FAIL: [REQ_RESET] reset_active_after_draw_attempt: busy_o not deasserted after reset, got 1
       Time: 66000 Scope: tb_REQ_RESET.check_reset_state

### Requirement Group `[REQ_RESET]`
Requirement: When rst_i is asserted, the module must reset all internal state and outputs to their
default values. This includes clearing the FSM state to wait_state, clearing all
line-drawing registers, and deasserting busy_o, valid_o, and x_major_o.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Reset active check
Test 2: Reset release check
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:63: FAIL: [REQ_RESET] busy_o not deasserted. Expected 0, got 1
       Time: 66000 Scope: tb_REQ_RESET.check_reset_state

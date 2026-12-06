### Requirement Group `[REQ_RESET]`
Requirement: When rst_i is asserted, the module must reset all internal state and outputs to their
default values. This includes clearing the FSM state to wait_state, clearing all
line-drawing registers, and deasserting busy_o, valid_o, and x_major_o.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Reset active from idle state
Test 1 PASSED
Test 2: Reset release and operation check
Test 2a: Apply reset while module is active
Test 2a PASSED
Test 2b: Drive to active after second reset
Test 2b PASSED
Test 3: Reset during raster_state
Test 3 PASSED
Test 4: Reset with non-zero inputs
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:64: FAIL: [REQ_RESET] busy_o not deasserted after reset. Expected 0, got 1
       Time: 250000 Scope: tb_REQ_RESET.check_reset_state

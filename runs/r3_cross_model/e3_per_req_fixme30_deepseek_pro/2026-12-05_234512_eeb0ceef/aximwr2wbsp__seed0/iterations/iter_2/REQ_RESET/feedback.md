### Requirement Group `[REQ_RESET]`
Requirement: When the active-low reset is asserted, all internal state and output
control signals must be cleared to their reset values. This includes
FIFO pointers, length counters, filling flag, Wishbone cycle/strobe,
error state, and error FIFO. The reset behavior takes precedence over
any other concurrent operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Checking reset asserted state
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:143: FAIL: [REQ_RESET] awready not 0 during reset, got 1
       Time: 45000 Scope: tb_REQ_RESET.check_reset_state

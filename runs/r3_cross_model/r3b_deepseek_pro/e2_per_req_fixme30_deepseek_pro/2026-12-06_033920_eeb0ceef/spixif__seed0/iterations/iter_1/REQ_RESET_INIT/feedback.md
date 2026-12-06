### Requirement Group `[REQ_RESET_INIT]`
Requirement: Upon assertion of the active-high reset signal Rst, all internal state registers and counters must be initialized to their reset values. This includes clearing the direction, clock configuration, rate, load, counter, shift registers, slave select, read enable, and FIFO flags.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Reset with default inputs
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:66: FAIL: [REQ_RESET_INIT] SS not 1 after reset, got 0
       Time: 85000 Scope: tb_REQ_RESET_INIT.check_reset_values

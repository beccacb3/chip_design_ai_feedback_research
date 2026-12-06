### Requirement Group `[REQ_RESET_INIT]`
Requirement: Upon assertion of the active-high reset signal Rst, all internal state registers and counters must be initialized to their reset values. This includes clearing the direction, clock configuration, rate, load, counter, shift registers, slave select, read enable, and FIFO flags.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_INIT.sv:97: FAIL: [REQ_RESET_INIT] SS is not initialized to 1
       Time: 40000 Scope: tb_REQ_RESET_INIT.check_initial_state

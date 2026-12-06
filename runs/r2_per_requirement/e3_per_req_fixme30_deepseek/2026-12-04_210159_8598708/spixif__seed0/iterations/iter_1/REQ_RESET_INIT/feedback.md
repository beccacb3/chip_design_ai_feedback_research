### Requirement Group `[REQ_RESET_INIT]`
Requirement: Upon assertion of the active-high reset signal Rst, all internal state registers and counters must be initialized to their reset values. This includes clearing the direction, clock configuration, rate, load, counter, shift registers, slave select, read enable, and FIFO flags.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:151: FAIL: [REQ_RESET_INIT] SS not high during reset
       Time: 15000 Scope: tb_REQ_RESET_INIT

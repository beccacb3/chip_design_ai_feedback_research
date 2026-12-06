### Requirement Group `[REQ_RESET_INIT]`
Requirement: Upon assertion of the active-high reset signal Rst, all internal state registers and counters must be initialized to their reset values. This includes clearing the direction, clock configuration, rate, load, counter, shift registers, slave select, read enable, and FIFO flags.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Basic reset initialization
Test 2: Reset with LSB=1, Mode=01, Rate=111
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_INIT.sv:196: FAIL: [REQ_RESET_INIT] SCK changed after reset release with config. Expected 0, got 1
       Time: 255000 Scope: tb_REQ_RESET_INIT.test_reset_with_config

### Requirement Group `[REQ_PRNG]`
Requirement: The core includes a pseudo-random number generator (PRNG) that shifts and XORs its bits on each clock cycle. The PRNG value can be read via its SFR address.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_PRNG] Testing prng_reset_asserted
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:223: FAIL: [REQ_PRNG] Testbench timeout
       Time: 100000000 Scope: tb_REQ_PRNG

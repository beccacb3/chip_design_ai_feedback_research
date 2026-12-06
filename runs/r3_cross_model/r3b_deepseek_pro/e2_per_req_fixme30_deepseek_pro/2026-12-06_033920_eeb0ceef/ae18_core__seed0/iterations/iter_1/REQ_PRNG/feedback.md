### Requirement Group `[REQ_PRNG]`
Requirement: The core includes a pseudo-random number generator (PRNG) that shifts and XORs its bits on each clock cycle. The PRNG value can be read via its SFR address.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: PRNG reset asserted
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:476: FAIL: [REQ_PRNG] Timeout - simulation did not complete
       Time: 1000000000 Scope: tb_REQ_PRNG

### Requirement Group `[REQ_PRNG]`
Requirement: The core includes a pseudo-random number generator (PRNG) that shifts and XORs its bits on each clock cycle. The PRNG value can be read via its SFR address.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:140: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:191: warning: task definition for "test_prng_reset_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:502: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:502: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:503: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:503: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:396: warning: task definition for "test_prng_operating_zero_state" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PRNG.sv:533: warning: task definition for "test_read_prng" has an empty port declaration list!

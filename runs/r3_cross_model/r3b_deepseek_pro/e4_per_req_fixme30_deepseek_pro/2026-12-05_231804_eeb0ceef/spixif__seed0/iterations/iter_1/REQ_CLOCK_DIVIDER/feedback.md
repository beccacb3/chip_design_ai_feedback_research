### Requirement Group `[REQ_CLOCK_DIVIDER]`
Requirement: The clock enable counter CE_Cntr divides the system clock to generate the SPI clock rate. When CE is asserted, the counter is reloaded with a value based on the configured rate rRate. When SS is asserted (low), the counter decrements each clock cycle, and CE is asserted when the counter reaches zero or Ld is set.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:42: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:61: warning: task definition for "wait_ss_low" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:66: warning: task definition for "wait_ss_high" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:73: warning: task definition for "test_rate_zero_reload" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:146: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:112: warning: task definition for "test_rate_max_reload" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:200: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:223: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:166: warning: task definition for "test_counter_decrementing" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:263: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:284: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:286: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:239: warning: task definition for "test_counter_reached_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:299: warning: task definition for "test_ce_on_ld" has an empty port declaration list!

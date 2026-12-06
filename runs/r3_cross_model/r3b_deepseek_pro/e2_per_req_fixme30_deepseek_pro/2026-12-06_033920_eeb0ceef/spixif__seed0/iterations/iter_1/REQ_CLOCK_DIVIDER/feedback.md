### Requirement Group `[REQ_CLOCK_DIVIDER]`
Requirement: The clock enable counter CE_Cntr divides the system clock to generate the SPI clock rate. When CE is asserted, the counter is reloaded with a value based on the configured rate rRate. When SS is asserted (low), the counter decrements each clock cycle, and CE is asserted when the counter reaches zero or Ld is set.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:41: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:61: warning: task definition for "wait_ss_low" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:66: warning: task definition for "wait_ss_high" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:92: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:90: error: Port ``expected_clks'' has already been declared a port.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:111: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:112: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:116: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:117: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:117: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:143: warning: task definition for "test_rate_max_reload" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:170: warning: task definition for "test_counter_decrementing" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:197: warning: task definition for "test_counter_reached_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:228: warning: task definition for "test_counter_only_decrements_when_SS_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:264: warning: task definition for "test_Ld_asserts_CE_during_SS_high" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:290: warning: task definition for "test_rate_change_during_transaction" has an empty port declaration list!

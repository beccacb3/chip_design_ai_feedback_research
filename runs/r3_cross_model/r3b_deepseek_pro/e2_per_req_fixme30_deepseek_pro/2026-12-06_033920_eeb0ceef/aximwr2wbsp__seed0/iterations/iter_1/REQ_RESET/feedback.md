### Requirement Group `[REQ_RESET]`
Requirement: When the active-low reset is asserted, all internal state and output
control signals must be cleared to their reset values. This includes
FIFO pointers, length counters, filling flag, Wishbone cycle/strobe,
error state, and error FIFO. The reset behavior takes precedence over
any other concurrent operation.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:99: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:107: warning: task definition for "release_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:113: warning: task definition for "init_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:135: warning: task definition for "check_reset_values" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:256: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:256: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:286: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:286: error: Syntax error in task arguments.

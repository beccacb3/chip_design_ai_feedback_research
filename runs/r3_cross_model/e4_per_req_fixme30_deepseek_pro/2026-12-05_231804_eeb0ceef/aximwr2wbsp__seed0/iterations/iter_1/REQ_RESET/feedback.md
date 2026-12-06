### Requirement Group `[REQ_RESET]`
Requirement: When the active-low reset is asserted, all internal state and output
control signals must be cleared to their reset values. This includes
FIFO pointers, length counters, filling flag, Wishbone cycle/strobe,
error state, and error FIFO. The reset behavior takes precedence over
any other concurrent operation.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:106: warning: task definition for "init_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:170: warning: task definition for "check_reset_values" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:215: warning: task definition for "apply_reset_and_check" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:64: error: port ``f_fifo_ahead'' is not a port of dut.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:64: error: port ``f_fifo_dhead'' is not a port of dut.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:64: error: port ``f_fifo_neck'' is not a port of dut.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:64: error: port ``f_fifo_torso'' is not a port of dut.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:64: error: port ``f_fifo_tail'' is not a port of dut.
5 error(s) during elaboration.

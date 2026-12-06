### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When RST is asserted high, the CRC register is asynchronously cleared to 0.
This reset takes priority over any enable or data processing behavior and
establishes the initial state for a new CRC computation.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:25: warning: task definition for "check_reset_clears_crc" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:55: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:61: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:55: error: Port ``expected'' has already been declared a port.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:62: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:71: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:72: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:72: error: malformed statement

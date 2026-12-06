### Requirement Group `[REQ_WB_ACKNOWLEDGE]`
Requirement: Generates the Wishbone acknowledge signal. The acknowledge is asserted on the clock
cycle following a valid bus cycle with strobe asserted, indicating completion of the
read or write operation.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:44: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:73: warning: task definition for "wb_read" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:84: warning: task definition for "check_ack_after_strobe" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:101: warning: task definition for "check_no_ack_without_strobe" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:151: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:151: error: Malformed event control expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:151: error: Invalid event control.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:166: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:166: error: Malformed event control expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ACKNOWLEDGE.sv:166: error: Invalid event control.

### Requirement Group `[REQ_STOP_BITS]`
Requirement: Validate the configured number of stop bits and detect invalid stop-bit values.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:76: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:181: warning: task definition for "test_one_stop_mode" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:217: warning: task definition for "test_two_stop_mode" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:253: warning: task definition for "test_first_stop_state" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:283: warning: task definition for "test_second_stop_state" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:318: warning: task definition for "test_valid_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:345: warning: task definition for "test_invalid_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:377: warning: task definition for "test_invalid_stop_two_stop_mode" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:423: warning: task definition for "test_invalid_second_stop" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:468: warning: task definition for "test_stop_with_parity" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:492: warning: task definition for "test_stop_with_7bit_data" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:120: error: A reference to a wire or reg (`num_data_bits') is not allowed in a constant expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:120: error: Part select expressions must be constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:120:      : This msb expression violates the rule: (num_data_bits)-('sd1)
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:120: error: A reference to a wire or reg (`num_data_bits') is not allowed in a constant expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:120: error: Part select expressions must be constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:120:      : This msb expression violates the rule: (num_data_bits)-('sd1)
4 error(s) during elaboration.

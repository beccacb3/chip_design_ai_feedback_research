### Requirement Group `[REQ_RECEIVE_TIMING]`
Requirement: The receiver uses CE_16x and the bit counter to control serial data sampling and FSM advancement.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:55: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:182: warning: task definition for "check_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:190: warning: task definition for "test_sampling_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:226: warning: task definition for "test_sampling_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:266: warning: task definition for "test_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:324: warning: task definition for "test_fsm_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:379: warning: task definition for "test_ce16x_pulsing" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:414: warning: task definition for "test_multiple_frames" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:460: warning: task definition for "test_parity_with_timing" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:560: warning: task definition for "test_two_stop_bits" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:595: warning: task definition for "test_framing_error" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:662: warning: task definition for "test_parity_error" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:737: warning: task definition for "test_reset_during_reception" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:782: warning: task definition for "test_7bit_parity_2stop" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:103: error: A reference to a wire or reg (`bit_count') is not allowed in a constant expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:103: error: Part select expressions must be constant.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:103:      : This msb expression violates the rule: (bit_count)-('sd1)
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:103: error: A reference to a wire or reg (`bit_count') is not allowed in a constant expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:103: error: Part select expressions must be constant.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:103:      : This msb expression violates the rule: (bit_count)-('sd1)
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:104: error: A reference to a wire or reg (`bit_count') is not allowed in a constant expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:104: error: Part select expressions must be constant.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:104:      : This msb expression violates the rule: (bit_count)-('sd1)
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:104: error: A reference to a wire or reg (`bit_count') is not allowed in a constant expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:104: error: Part select expressions must be constant.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_TIMING.sv:104:      : This msb expression violates the rule: (bit_count)-('sd1)
8 error(s) during elaboration.

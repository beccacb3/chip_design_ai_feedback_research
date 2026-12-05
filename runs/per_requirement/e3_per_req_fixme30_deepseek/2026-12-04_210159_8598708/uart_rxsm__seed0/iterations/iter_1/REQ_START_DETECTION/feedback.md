### Requirement Group `[REQ_START_DETECTION]`
Requirement: The receiver waits for a start bit and validates the start condition before receiving data.

### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:37: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:54: warning: task definition for "wait_idle" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:91: warning: task definition for "apply_ce_pulse" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:101: warning: task definition for "test_waiting_high" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:118: warning: task definition for "test_idle_low" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:138: warning: task definition for "test_start_low" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:155: warning: task definition for "test_start_high" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:175: warning: task definition for "test_start_validation" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:194: warning: task definition for "test_no_ce_start" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:213: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:213: error: syntax error in integer variable list.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:216: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:221: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:221: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:222: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:222: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:223: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:223: error: malformed statement
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:216: error: Incomprehensible for loop.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:211: warning: task definition for "test_start_configs" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:237: warning: task definition for "test_start_parity" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:254: warning: task definition for "test_start_stick_parity" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:271: warning: task definition for "test_start_8bit" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:287: warning: task definition for "test_start_2stop" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:303: warning: task definition for "test_start_after_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:319: warning: task definition for "test_continuous_ce" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:340: warning: task definition for "test_start_glitch" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:364: warning: task definition for "test_ce_timing" has an empty port declaration list!

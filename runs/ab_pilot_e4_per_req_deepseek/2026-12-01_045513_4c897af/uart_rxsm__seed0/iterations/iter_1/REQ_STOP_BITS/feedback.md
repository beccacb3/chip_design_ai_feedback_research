### Requirement Group `[REQ_STOP_BITS]`
Requirement: Validate the configured number of stop bits and detect invalid stop-bit values.

### compile feedback
Compilation failed:
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:101: error: A reference to a wire or reg (`data_len') is not allowed in a constant expression.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:101: error: Part select expressions must be constant.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:101:      : This msb expression violates the rule: (data_len)?('sd7):('sd6)
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:101: error: A reference to a wire or reg (`data_len') is not allowed in a constant expression.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:101: error: Part select expressions must be constant.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:101:      : This msb expression violates the rule: (data_len)?('sd7):('sd6)
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:102: error: A reference to a wire or reg (`data_len') is not allowed in a constant expression.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:102: error: Part select expressions must be constant.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:102:      : This msb expression violates the rule: (data_len)?('sd7):('sd6)
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:102: error: A reference to a wire or reg (`data_len') is not allowed in a constant expression.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:102: error: Part select expressions must be constant.
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:102:      : This msb expression violates the rule: (data_len)?('sd7):('sd6)
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:472: error: Unable to bind wire/reg/memory `RxSM' in `tb_REQ_STOP_BITS'
/work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_STOP_BITS.sv:472: error: Unable to elaborate condition expression.
Elaboration failed

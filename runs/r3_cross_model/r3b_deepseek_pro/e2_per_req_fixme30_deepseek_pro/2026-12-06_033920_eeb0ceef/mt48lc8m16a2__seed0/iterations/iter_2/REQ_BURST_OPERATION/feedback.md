### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:320: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:320: error: Malformed event control expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:320: error: Invalid event control.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:591: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:591: error: Malformed event control expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:591: error: Invalid event control.

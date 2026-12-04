### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:46: warning: task definition for "initialize_signals" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:118: sorry: Subroutine ports with unpacked dimensions are not yet supported.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:102: sorry: Subroutine ports with unpacked dimensions are not yet supported.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:156: error: Array write_data needs an array index here.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:163: error: Cannot assign to array read_data_arr. Did you forget a word index?
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:163: error: I give up on task port 3 expression: read_data_arr
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:222: error: Array write_data needs an array index here.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:229: error: Cannot assign to array read_data_arr. Did you forget a word index?
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:229: error: I give up on task port 3 expression: read_data_arr
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:109: error: Dq is not a valid l-value in tb_REQ_BURST_OPERATION.write_burst.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:5:      : Dq is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:114: error: Dq is not a valid l-value in tb_REQ_BURST_OPERATION.write_burst.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:5:      : Dq is declared here as wire.
8 error(s) during elaboration.

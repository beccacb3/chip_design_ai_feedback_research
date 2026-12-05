### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:46: warning: task definition for "initialize_signals" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:156: sorry: Net write_data expects 1, but got 0.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:156: error: The expression 'write_data' cannot be implicitly cast to the target type.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:163: error: Cannot assign to array read_data_arr. Did you forget a word index?
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:163: error: I give up on task port 3 expression: read_data_arr
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:173: error: Concatenation operand "((start_col['sd1:'sd0])+(i['sd1:'sd0]))%('sd4)" has indefinite width.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:174: error: Concatenation operand "((start_col['sd2:'sd0])+(i['sd2:'sd0]))%('sd8)" has indefinite width.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:213: sorry: Net write_data expects 1, but got 0.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:213: error: The expression 'write_data' cannot be implicitly cast to the target type.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:220: error: Cannot assign to array read_data_arr. Did you forget a word index?
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:220: error: I give up on task port 3 expression: read_data_arr
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:33: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:33: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:33:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
10 error(s) during elaboration.

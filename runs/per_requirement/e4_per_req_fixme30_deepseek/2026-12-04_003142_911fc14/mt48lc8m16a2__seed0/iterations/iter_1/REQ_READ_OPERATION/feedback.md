### Requirement Group `[REQ_READ_OPERATION]`
Requirement: A read command is issued to an activated bank. The command is placed in the pipeline
with the column address and bank address, and the CAS latency determines the pipeline
stage. When the read command reaches the head of the pipeline, the data from the
addressed memory location is read and driven onto the DQ bus after the access time.
Data masking via DQM can inhibit output on individual byte lanes. This requirement
verifies that read commands are correctly pipelined and that data is read from the
correct bank and column.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:61: warning: task definition for "init_memory" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:78: warning: task definition for "precharge_all" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:28: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:28: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:28:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
2 error(s) during elaboration.

### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:40: warning: task definition for "init_signals" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:54: warning: task definition for "nop" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:133: warning: task definition for "burst_terminate" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:151: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:159: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:162: error: Syntax error in task/function port declaration.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:163: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:167: error: malformed statement
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:179: warning: task definition for "test_burst_terminate_cas_latency_3" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:216: warning: task definition for "test_burst_terminate_cas_latency_2" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:253: warning: task definition for "test_terminate_active_read" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:294: warning: task definition for "test_terminate_active_write" has an empty port declaration list!

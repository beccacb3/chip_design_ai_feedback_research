### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        15 ns ERROR: tRCD violation during Read or Write to Bank 0
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_TERMINATE.sv:95: FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3 failed to disable data output.
       Time: 55000 Scope: tb_REQ_BURST_TERMINATE.burst_terminate_cas_latency_3

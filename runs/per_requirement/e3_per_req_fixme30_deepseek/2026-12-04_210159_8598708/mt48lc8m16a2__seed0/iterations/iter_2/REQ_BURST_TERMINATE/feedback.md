### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        35 ns ERROR: all banks must be Precharge before Load Mode Register
at time        35 ns ERROR: tRC violation during Load Mode Register
at time        65 ns ERROR: Bank 0 is not Precharged.
at time        65 ns ERROR: tRC violation during Activate bank = 0
at time       125 ns ERROR: tWR violation during Precharge all bank
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_TERMINATE.sv:184: FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3 first data: Expected a5a5, got zzzz
       Time: 236000 Scope: tb_REQ_BURST_TERMINATE.check_dq_data

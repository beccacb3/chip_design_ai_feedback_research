### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        15 ns ERROR: Bank 0 is not Precharged.
at time        15 ns ERROR: tMRD violation during Activate bank = 0
at time        15 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_TERMINATE.sv:98: FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3 failed to disable data output.
       Time: 46000 Scope: tb_REQ_BURST_TERMINATE.burst_terminate_cas_latency_3

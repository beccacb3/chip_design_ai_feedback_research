### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: burst_terminate_cas_latency_2
at time       155 ns ERROR: All banks must be Precharge before Auto Refresh
at time       235 ns ERROR: All banks must be Precharge before Auto Refresh
at time       315 ns ERROR: all banks must be Precharge before Load Mode Register
PASS: burst_terminate_cas_latency_2
Running test: burst_terminate_cas_latency_3
at time       625 ns ERROR: All banks must be Precharge before Auto Refresh
at time       705 ns ERROR: All banks must be Precharge before Auto Refresh
at time       785 ns ERROR: all banks must be Precharge before Load Mode Register
at time       825 ns ERROR: Bank 1 is not Precharged.
PASS: burst_terminate_cas_latency_3
Running test: terminate_active_read
at time      1105 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1185 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1265 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1305 ns ERROR: Bank 2 is not Precharged.
at time      1365 ns ERROR: tWR violation during Precharge bank 2
at time      1505 ns ERROR: tWR violation during Precharge bank 2
PASS: terminate_active_read
Running test: terminate_active_write
at time      1815 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1895 ns ERROR: All banks must be Precharge before Auto Refresh
at time      1975 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2015 ns ERROR: Bank 3 is not Precharged.
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:172: FAIL: [REQ_BURST_TERMINATE] Dq expected 1111 but got zzzz
       Time: 2211000 Scope: tb_REQ_BURST_TERMINATE.check_dq_value

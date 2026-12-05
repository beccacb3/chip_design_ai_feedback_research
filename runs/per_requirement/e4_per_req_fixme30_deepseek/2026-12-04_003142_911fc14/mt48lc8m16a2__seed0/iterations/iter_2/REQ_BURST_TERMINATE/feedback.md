### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing burst terminate with CAS latency 3...
at time       175 ns ERROR: tRC violation during Auto Refresh
at time       205 ns ERROR: tRC violation during Load Mode Register
at time       235 ns ERROR: tRC violation during Activate bank = 0
at time       305 ns ERROR: tWR violation during Precharge bank 0
Testing burst terminate with CAS latency 2...
at time       625 ns ERROR: tRC violation during Auto Refresh
at time       655 ns ERROR: tRC violation during Load Mode Register
at time       685 ns ERROR: tRC violation during Activate bank = 1
at time       755 ns ERROR: tWR violation during Precharge bank 1
Testing burst terminate during active read...
at time      1065 ns ERROR: tRC violation during Auto Refresh
at time      1095 ns ERROR: tRC violation during Load Mode Register
at time      1125 ns ERROR: tRC violation during Activate bank = 2
at time      1195 ns ERROR: tWR violation during Precharge bank 2
Testing burst terminate during active write...
at time      1535 ns ERROR: tRC violation during Auto Refresh
at time      1565 ns ERROR: tRC violation during Load Mode Register
at time      1595 ns ERROR: tRC violation during Activate bank = 3
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_TERMINATE.sv:337: FAIL: [REQ_BURST_TERMINATE] Data output not disabled after terminating active write
       Time: 1786000 Scope: tb_REQ_BURST_TERMINATE.test_terminate_active_write

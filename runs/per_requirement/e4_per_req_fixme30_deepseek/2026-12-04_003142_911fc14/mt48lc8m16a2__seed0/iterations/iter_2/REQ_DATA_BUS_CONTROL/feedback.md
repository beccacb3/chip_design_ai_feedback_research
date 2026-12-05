### Requirement Group `[REQ_DATA_BUS_CONTROL]`
Requirement: The bidirectional data bus is driven by the DQ register during read operations and
receives data during write operations. When data output is disabled, the DQ bus is
placed in high-impedance state. The data bus is also masked according to the DQM
signals during both read and write operations. This requirement verifies that the
data bus is correctly driven, tri-stated, and masked.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        75 ns ERROR: all banks must be Precharge before Load Mode Register
at time        75 ns ERROR: tMRD violation during Load Mode Register
at time       125 ns ERROR: Bank 0 is not Precharged.
at time       135 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:143: FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled - Expected a5a5, got zzzz
       Time: 270000 Scope: tb_REQ_DATA_BUS_CONTROL.test_read_output_enabled

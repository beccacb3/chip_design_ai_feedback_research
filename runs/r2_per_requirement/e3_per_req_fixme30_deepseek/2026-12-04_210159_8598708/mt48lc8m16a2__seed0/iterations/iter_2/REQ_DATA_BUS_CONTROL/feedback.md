### Requirement Group `[REQ_DATA_BUS_CONTROL]`
Requirement: The bidirectional data bus is driven by the DQ register during read operations and
receives data during write operations. When data output is disabled, the DQ bus is
placed in high-impedance state. The data bus is also masked according to the DQM
signals during both read and write operations. This requirement verifies that the
data bus is correctly driven, tri-stated, and masked.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        65 ns ERROR: tRC violation during Auto Refresh
at time        65 ns ERROR: tRP violation during Auto Refresh
at time        85 ns ERROR: tRC violation during Auto Refresh
at time       105 ns ERROR: tRC violation during Load Mode Register
at time       135 ns ERROR: tRC violation during Activate bank = 0
at time       175 ns ERROR: tRAS violation during Precharge all bank
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:124: FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled - Expected a5a5, got zzzz
       Time: 267000 Scope: tb_REQ_DATA_BUS_CONTROL.check_dq

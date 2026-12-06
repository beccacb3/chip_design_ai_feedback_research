### Requirement Group `[REQ_DATA_BUS_CONTROL]`
Requirement: The bidirectional data bus is driven by the DQ register during read operations and
receives data during write operations. When data output is disabled, the DQ bus is
placed in high-impedance state. The data bus is also masked according to the DQM
signals during both read and write operations. This requirement verifies that the
data bus is correctly driven, tri-stated, and masked.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      2045 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2135 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2225 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2345 ns ERROR: tWR violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:200: FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Dq = zzzz, expected a5a5
       Time: 2446000 Scope: tb_REQ_DATA_BUS_CONTROL.check_dq_value

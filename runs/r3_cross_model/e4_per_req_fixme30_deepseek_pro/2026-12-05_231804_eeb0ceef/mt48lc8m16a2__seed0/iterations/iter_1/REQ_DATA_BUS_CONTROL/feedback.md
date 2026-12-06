### Requirement Group `[REQ_DATA_BUS_CONTROL]`
Requirement: The bidirectional data bus is driven by the DQ register during read operations and
receives data during write operations. When data output is disabled, the DQ bus is
placed in high-impedance state. The data bus is also masked according to the DQM
signals during both read and write operations. This requirement verifies that the
data bus is correctly driven, tri-stated, and masked.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        95 ns ERROR: tMRD violation during Load Mode Register
at time       105 ns ERROR: tMRD violation during Load Mode Register
at time       115 ns ERROR: tMRD violation during Activate bank = 0
at time       125 ns ERROR: Bank 0 is not Precharged.
at time       135 ns ERROR: Bank 0 is not Precharged.
at time       175 ns ERROR: tWR violation during Precharge bank 0
at time       205 ns ERROR: tRP violation during Activate bank 0
at time       215 ns ERROR: Bank 0 is not Precharged.
at time       225 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:149: FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Dq = zzzz, expected a5a5
       Time: 256000 Scope: tb_REQ_DATA_BUS_CONTROL.check_dq_value

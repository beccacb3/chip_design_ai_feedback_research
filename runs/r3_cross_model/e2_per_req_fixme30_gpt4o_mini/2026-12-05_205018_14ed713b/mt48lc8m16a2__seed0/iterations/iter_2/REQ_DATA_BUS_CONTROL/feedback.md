### Requirement Group `[REQ_DATA_BUS_CONTROL]`
Requirement: The bidirectional data bus is driven by the DQ register during read operations and
receives data during write operations. When data output is disabled, the DQ bus is
placed in high-impedance state. The data bus is also masked according to the DQM
signals during both read and write operations. This requirement verifies that the
data bus is correctly driven, tri-stated, and masked.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        15 ns ERROR: Bank 0 is not Precharged.
at time        15 ns ERROR: tMRD violation during Activate bank = 0
at time        15 ns ERROR: tRC violation during Activate bank = 0
at time        35 ns ERROR: Bank 0 is not Precharged.
at time        35 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:99: FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Dq not driven correctly.
       Time: 45000 Scope: tb_REQ_DATA_BUS_CONTROL.test_read_output_enabled

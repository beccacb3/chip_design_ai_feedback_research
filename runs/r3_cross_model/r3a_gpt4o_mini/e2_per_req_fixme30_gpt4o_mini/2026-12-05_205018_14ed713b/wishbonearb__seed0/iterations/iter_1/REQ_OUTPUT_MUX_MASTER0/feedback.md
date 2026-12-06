### Requirement Group `[REQ_OUTPUT_MUX_MASTER0]`
Requirement: When muxSel selects master 0 (value 2'b00), the arbiter forwards master 0's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER0.sv:81: FAIL: [REQ_OUTPUT_MUX_MASTER0] Master 0 should be granted access
       Time: 25000 Scope: tb_REQ_OUTPUT_MUX_MASTER0.test_mux_selects_master0

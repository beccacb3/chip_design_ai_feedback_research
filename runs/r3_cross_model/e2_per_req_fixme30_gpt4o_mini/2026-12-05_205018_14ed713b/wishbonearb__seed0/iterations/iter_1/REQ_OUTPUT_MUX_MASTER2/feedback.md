### Requirement Group `[REQ_OUTPUT_MUX_MASTER2]`
Requirement: When muxSel selects master 2 (value 2'b10), the arbiter forwards master 2's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:88: FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high.
       Time: 30000 Scope: tb_REQ_OUTPUT_MUX_MASTER2.test_mux_selects_master2

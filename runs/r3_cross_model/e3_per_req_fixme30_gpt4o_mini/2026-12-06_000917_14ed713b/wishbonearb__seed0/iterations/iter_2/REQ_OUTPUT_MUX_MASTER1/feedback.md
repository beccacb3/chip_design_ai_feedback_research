### Requirement Group `[REQ_OUTPUT_MUX_MASTER1]`
Requirement: When muxSel selects master 1 (value 2'b01), the arbiter forwards master 1's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER1.sv:79: FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access
       Time: 30000 Scope: tb_REQ_OUTPUT_MUX_MASTER1.mux_selects_master1

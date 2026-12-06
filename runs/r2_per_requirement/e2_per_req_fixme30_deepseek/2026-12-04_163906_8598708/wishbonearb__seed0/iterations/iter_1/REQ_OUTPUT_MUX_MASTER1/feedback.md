### Requirement Group `[REQ_OUTPUT_MUX_MASTER1]`
Requirement: When muxSel selects master 1 (value 2'b01), the arbiter forwards master 1's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: mux_selects_master1
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER1.sv:52: FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted
       Time: 26000 Scope: tb_REQ_OUTPUT_MUX_MASTER1

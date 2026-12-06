### Requirement Group `[REQ_OUTPUT_MUX_MASTER0]`
Requirement: When muxSel selects master 0 (value 2'b00), the arbiter forwards master 0's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: mux_selects_master0
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER0.sv:103: FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0: gnt0 not asserted
       Time: 26000 Scope: tb_REQ_OUTPUT_MUX_MASTER0.test_mux_selects_master0

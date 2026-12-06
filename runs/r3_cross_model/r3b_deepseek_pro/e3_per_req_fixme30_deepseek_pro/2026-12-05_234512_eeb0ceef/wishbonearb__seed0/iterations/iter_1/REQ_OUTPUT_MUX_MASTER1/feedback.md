### Requirement Group `[REQ_OUTPUT_MUX_MASTER1]`
Requirement: When muxSel selects master 1 (value 2'b01), the arbiter forwards master 1's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: mux_selects_master1
Running: mux_selects_master1_with_strobe
Running: mux_selects_master1_write
Running: distinct_master_data
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER1.sv:271: FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 not asserted after master1 release
       Time: 235000 Scope: tb_REQ_OUTPUT_MUX_MASTER1

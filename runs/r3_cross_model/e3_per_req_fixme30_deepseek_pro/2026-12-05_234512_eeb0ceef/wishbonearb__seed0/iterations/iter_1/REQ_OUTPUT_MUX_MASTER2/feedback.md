### Requirement Group `[REQ_OUTPUT_MUX_MASTER2]`
Requirement: When muxSel selects master 2 (value 2'b10), the arbiter forwards master 2's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: mux_selects_master2
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:177: FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not deasserted after release
       Time: 65000 Scope: tb_REQ_OUTPUT_MUX_MASTER2.test_mux_selects_master2

### Requirement Group `[REQ_OUTPUT_MUX_MASTER2]`
Requirement: When muxSel selects master 2 (value 2'b10), the arbiter forwards master 2's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: mux_selects_master2
Running: mux_selects_master2_with_strobe
Running: mux_selects_master2_write
Running: distinct_master_data
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:122: FAIL: [REQ_OUTPUT_MUX_MASTER2] Timeout waiting for gnt2 assertion
       Time: 575000 Scope: tb_REQ_OUTPUT_MUX_MASTER2.wait_for_gnt2

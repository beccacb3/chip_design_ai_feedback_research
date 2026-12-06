### Requirement Group `[REQ_OUTPUT_MUX_MASTER0]`
Requirement: When muxSel selects master 0 (value 2'b00), the arbiter forwards master 0's address, data, strobe, and write-enable signals to the bus outputs.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER0.sv:200: FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: Timeout waiting for gnt0
       Time: 1245000 Scope: tb_REQ_OUTPUT_MUX_MASTER0.$unm_blk_31

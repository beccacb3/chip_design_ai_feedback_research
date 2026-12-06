### Requirement Group `[REQ_OUTPUT_MUX_MASTER2]`
Requirement: When muxSel selects master 2 (value 2'b10), the arbiter forwards master 2's address, data, strobe, and write-enable signals to the bus outputs.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:61: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:71: warning: task definition for "init_masters" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:115: warning: task definition for "wait_for_gnt2" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:128: warning: task definition for "release_master2" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:269: error: gnt0 Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:269: error: I give up on task port 1 expression: gnt0
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:276: error: gnt1 Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_MASTER2.sv:276: error: I give up on task port 1 expression: gnt1
2 error(s) during elaboration.

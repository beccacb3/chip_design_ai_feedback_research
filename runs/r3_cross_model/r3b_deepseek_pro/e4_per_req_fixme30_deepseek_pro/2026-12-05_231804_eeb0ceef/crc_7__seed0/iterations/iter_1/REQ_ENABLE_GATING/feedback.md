### Requirement Group `[REQ_ENABLE_GATING]`
Requirement: When RST is low and Enable is low, the CRC register retains its current value.
No shift or XOR update occurs, preserving the intermediate CRC state for
later continuation when Enable is asserted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:24: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:44: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:44: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:67: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:66: error: Port ``expected_crc'' has already been declared a port.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:71: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:72: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:77: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:78: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:78: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ENABLE_GATING.sv:226: syntax error
I give up.

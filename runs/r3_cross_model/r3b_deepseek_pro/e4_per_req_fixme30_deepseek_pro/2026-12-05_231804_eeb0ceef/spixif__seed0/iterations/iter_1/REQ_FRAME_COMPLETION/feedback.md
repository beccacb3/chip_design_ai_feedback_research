### Requirement Group `[REQ_FRAME_COMPLETION]`
Requirement: When a full byte has been transmitted and received (TC_BitCnt and CE_OSR), the frame end flag FRE is asserted if DAV is high, indicating the frame is complete. The slave select SS is deasserted (high) when the load signal Ld_OSR is asserted, ending the transfer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:54: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:83: warning: task definition for "wait_ss_low" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:96: warning: task definition for "wait_ss_high" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:109: warning: task definition for "wait_fre_high" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:269: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:269: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:288: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:288: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:306: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:306: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:324: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:324: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:342: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:342: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:399: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:399: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:414: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:414: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:427: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:427: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:471: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:471: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:489: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_FRAME_COMPLETION.sv:489: error: Syntax error in task arguments.

### Requirement Group `[REQ_LINK_REG_DST]`
Requirement: The EX_LinkRegDst signal must be generated combinationally based on EX_Link and
EX_RegDst. It is 2'b10 for link operations, 2'b01 when the rd field specifies the
destination, and 2'b00 when the rt field specifies the destination.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_LINK_REG_DST.sv:138: error: Unable to bind wire/reg/memory `EX_RegDst' in `tb_REQ_LINK_REG_DST.check_link_reg_dst'
1 error(s) during elaboration.

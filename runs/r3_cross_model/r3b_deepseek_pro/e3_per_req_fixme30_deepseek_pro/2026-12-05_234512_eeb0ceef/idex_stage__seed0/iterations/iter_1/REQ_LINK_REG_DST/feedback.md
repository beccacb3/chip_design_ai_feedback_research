### Requirement Group `[REQ_LINK_REG_DST]`
Requirement: The EX_LinkRegDst signal must be generated combinationally based on EX_Link and
EX_RegDst. It is 2'b10 for link operations, 2'b01 when the rd field specifies the
destination, and 2'b00 when the rt field specifies the destination.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_LINK_REG_DST.sv:233: FAIL: [REQ_LINK_REG_DST] Scenario 'during_id_stall': Expected EX_LinkRegDst = 00, got 01
       Time: 136000 Scope: tb_REQ_LINK_REG_DST.check_link_reg_dst

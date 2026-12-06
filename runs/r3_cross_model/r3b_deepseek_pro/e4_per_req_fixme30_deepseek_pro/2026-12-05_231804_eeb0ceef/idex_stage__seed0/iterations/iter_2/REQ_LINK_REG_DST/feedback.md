### Requirement Group `[REQ_LINK_REG_DST]`
Requirement: The EX_LinkRegDst signal must be generated combinationally based on EX_Link and
EX_RegDst. It is 2'b10 for link operations, 2'b01 when the rd field specifies the
destination, and 2'b00 when the rt field specifies the destination.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_LINK_REG_DST.sv:223: FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst = 00, expected 10 (ID_Link=1, ID_RegDst=0, EX_Link=0)
       Time: 35000 Scope: tb_REQ_LINK_REG_DST.check_linkregdst

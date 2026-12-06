### Requirement Group `[REQ_LINK_REG_DST]`
Requirement: The EX_LinkRegDst signal must be generated combinationally based on EX_Link and
EX_RegDst. It is 2'b10 for link operations, 2'b01 when the rd field specifies the
destination, and 2'b00 when the rt field specifies the destination.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_LINK_REG_DST.sv:251: FAIL: [REQ_LINK_REG_DST] After flush, EX_LinkRegDst = 10, expected 2'b00
       Time: 126000 Scope: tb_REQ_LINK_REG_DST

### Requirement Group `[REQ_LINK_REG_DST]`
Requirement: The EX_LinkRegDst signal must be generated combinationally based on EX_Link and
EX_RegDst. It is 2'b10 for link operations, 2'b01 when the rd field specifies the
destination, and 2'b00 when the rt field specifies the destination.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_LINK_REG_DST.sv:268: FAIL: [REQ_LINK_REG_DST] Combinational check: Expected EX_LinkRegDst = 2'b00, got 10
       Time: 61000 Scope: tb_REQ_LINK_REG_DST

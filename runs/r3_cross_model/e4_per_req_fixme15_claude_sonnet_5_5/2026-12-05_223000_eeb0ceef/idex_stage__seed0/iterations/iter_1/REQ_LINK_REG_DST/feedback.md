### Requirement Group `[REQ_LINK_REG_DST]`
Requirement: The EX_LinkRegDst signal must be generated combinationally based on EX_Link and
EX_RegDst. It is 2'b10 for link operations, 2'b01 when the rd field specifies the
destination, and 2'b00 when the rt field specifies the destination.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_LINK_REG_DST.sv:37: FAIL: [REQ_LINK_REG_DST] EX_Stall hold: got 10 exp 01
       Time: 356000 Scope: tb_REQ_LINK_REG_DST.check

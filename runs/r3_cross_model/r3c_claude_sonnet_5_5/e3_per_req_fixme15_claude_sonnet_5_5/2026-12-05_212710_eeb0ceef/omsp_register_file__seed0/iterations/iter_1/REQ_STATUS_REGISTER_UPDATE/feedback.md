### Requirement Group `[REQ_STATUS_REGISTER_UPDATE]`
Requirement: The status register r2 is updated on each clock edge. When reg_sr_clr is asserted, r2 is cleared to zero. Otherwise, the status flags (carry, zero, negative, overflow) are updated from alu_stat when the corresponding alu_stat_wr bits are set, or from the destination value when r2_wr is asserted, or retain their previous values. The upper bits [7:3] are updated from the destination value when r2_wr is asserted, otherwise retained.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:33: FAIL: [REQ_STATUS_REGISTER_UPDATE] control bits mismatch clear priority
       Time: 116000 Scope: tb_REQ_STATUS_REGISTER_UPDATE.chk

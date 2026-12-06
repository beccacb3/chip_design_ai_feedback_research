### Requirement Group `[REQ_STATUS_REGISTER_UPDATE]`
Requirement: The status register r2 is updated on each clock edge. When reg_sr_clr is asserted, r2 is cleared to zero. Otherwise, the status flags (carry, zero, negative, overflow) are updated from alu_stat when the corresponding alu_stat_wr bits are set, or from the destination value when r2_wr is asserted, or retain their previous values. The upper bits [7:3] are updated from the destination value when r2_wr is asserted, otherwise retained.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Reset state verified: r2 = 0000
Test: sr_clear_active
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:99: FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_clear_active_pre_write: status mismatch. Expected 1111, got 0111
       Time: 36000 Scope: tb_REQ_STATUS_REGISTER_UPDATE.wait_clock_and_check

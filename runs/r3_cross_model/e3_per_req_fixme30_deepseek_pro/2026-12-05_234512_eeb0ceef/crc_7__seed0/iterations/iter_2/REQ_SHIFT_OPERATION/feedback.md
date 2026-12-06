### Requirement Group `[REQ_SHIFT_OPERATION]`
Requirement: When reset is inactive and Enable is asserted, the CRC state shifts with polynomial feedback. The specification calls this a right shift; the RTL transfers bits toward higher bit indices.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: enabled_shift_with_bitval_zero
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_SHIFT_OPERATION.sv:67: FAIL: [REQ_SHIFT_OPERATION] After enabled cycle with BITVAL=1, CRC expected 1001000, got 0001001
       Time: 116000 Scope: tb_REQ_SHIFT_OPERATION.apply_enabled_cycle

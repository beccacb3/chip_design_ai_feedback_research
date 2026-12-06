### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Scenario: enabled_feedback_zero
Scenario: enabled_feedback_one
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:79: FAIL: [REQ_XOR_FEEDBACK_UPDATE] After enabled cycle with BITVAL=1, expected CRC=0001001, got 0000000
       Time: 75000 Scope: tb_REQ_XOR_FEEDBACK_UPDATE.apply_enabled_cycle

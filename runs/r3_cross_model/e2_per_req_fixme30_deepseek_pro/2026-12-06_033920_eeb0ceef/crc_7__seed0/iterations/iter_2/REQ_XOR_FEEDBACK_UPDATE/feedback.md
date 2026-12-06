### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting Test: enabled_feedback_zero
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:72: FAIL: [REQ_XOR_FEEDBACK_UPDATE] After enabled cycle with BITVAL=1, CRC=0x0, expected 0x9
       Time: 35000 Scope: tb_REQ_XOR_FEEDBACK_UPDATE.apply_enabled_cycle

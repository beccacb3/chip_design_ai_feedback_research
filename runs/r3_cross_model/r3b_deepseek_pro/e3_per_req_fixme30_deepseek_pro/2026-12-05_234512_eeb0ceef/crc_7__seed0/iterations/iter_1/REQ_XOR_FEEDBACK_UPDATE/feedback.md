### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:52: FAIL: [REQ_XOR_FEEDBACK_UPDATE] Mismatch after driving BITVAL=1 with prev_crc=0x00. Expected 0x09, got 0x00
       Time: 15000 Scope: tb_REQ_XOR_FEEDBACK_UPDATE.drive_bit_and_check

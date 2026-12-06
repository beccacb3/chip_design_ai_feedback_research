### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:60: FAIL: [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one_from_msb: Expected CRC = 0001001, got 1000001
       Time: 320000 Scope: tb_REQ_XOR_FEEDBACK_UPDATE.check_crc

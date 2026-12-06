### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:39: FAIL: [REQ_XOR_FEEDBACK_UPDATE] Expected CRC: 0000001, Got: 0001001
       Time: 40000 Scope: tb_REQ_XOR_FEEDBACK_UPDATE.check_crc

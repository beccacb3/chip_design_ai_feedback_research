### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:43: FAIL: [REQ_XOR_FEEDBACK_UPDATE] drive to 0000001: Expected CRC=0000001, got 0001001
       Time: 116000 Scope: tb_REQ_XOR_FEEDBACK_UPDATE.check_crc

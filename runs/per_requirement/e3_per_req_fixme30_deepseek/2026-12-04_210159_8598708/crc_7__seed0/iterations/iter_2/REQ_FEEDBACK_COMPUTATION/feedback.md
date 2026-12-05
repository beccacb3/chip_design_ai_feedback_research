### Requirement Group `[REQ_FEEDBACK_COMPUTATION]`
Requirement: The feedback signal inv is computed as the XOR of the current input bit
BITVAL and the most significant bit of the CRC register (CRC[6]).
This combinational value drives the feedback path for the shift-and-XOR
update when the module is enabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_FEEDBACK_COMPUTATION.sv:83: FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: expected CRC=1001000, got 0001001
       Time: 46000 Scope: tb_REQ_FEEDBACK_COMPUTATION.check_feedback

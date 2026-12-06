### Requirement Group `[REQ_FEEDBACK_COMPUTATION]`
Requirement: The feedback signal inv is computed as the XOR of the current input bit
BITVAL and the most significant bit of the CRC register (CRC[6]).
This combinational value drives the feedback path for the shift-and-XOR
update when the module is enabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: feedback_when_msb_zero_bitval_zero
  PASS
Test: feedback_when_msb_zero_bitval_one
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_FEEDBACK_COMPUTATION.sv:337: FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected CRC=1001000, got 0000000
       Time: 75000 Scope: tb_REQ_FEEDBACK_COMPUTATION

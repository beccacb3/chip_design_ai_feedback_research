### Requirement Group `[REQ_FEEDBACK_COMPUTATION]`
Requirement: The feedback signal inv is computed as the XOR of the current input bit
BITVAL and the most significant bit of the CRC register (CRC[6]).
This combinational value drives the feedback path for the shift-and-XOR
update when the module is enabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/crc_7__seed0/iterations/iter_1/req_tbs/tb_REQ_FEEDBACK_COMPUTATION.sv:60: FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch: Expected 0001000, got 0001001
       Time: 36000 Scope: tb_REQ_FEEDBACK_COMPUTATION.apply_bit_and_check

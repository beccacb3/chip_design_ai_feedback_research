### Requirement Group `[REQ_FEEDBACK_COMPUTATION]`
Requirement: The feedback signal inv is computed as the XOR of the current input bit
BITVAL and the most significant bit of the CRC register (CRC[6]).
This combinational value drives the feedback path for the shift-and-XOR
update when the module is enabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_FEEDBACK_COMPUTATION.sv:44: FAIL: [REQ_FEEDBACK_COMPUTATION] Feedback computation mismatch
       Time: 50000 Scope: tb_REQ_FEEDBACK_COMPUTATION.check_feedback

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing [REQ_RESET_INIT]...
  [REQ_RESET_INIT] PASSED
Testing [REQ_STATE_LOAD]...
  load_positive_predictor PASSED
  load_negative_predictor PASSED
  load_zero_predictor PASSED
  load_priority_over_valid PASSED
[REQ_STATE_LOAD] PASSED
Testing [REQ_DEQUANTIZATION]...
FATAL: /work/runs/r3_cross_model/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/testbench.sv:214: FAIL [post_edge]: outSamp mismatch. Expected 32768, got    16
       Time: 136000 Scope: tb_ima_adpcm_dec.check_outputs

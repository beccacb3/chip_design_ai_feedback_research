### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting IMA ADPCM Decoder Testbench
========================================
[REQ_RESET_INIT] Testing reset initialization...
[REQ_RESET_INIT] PASSED
[REQ_STATE_LOAD] Testing state load...
[REQ_STATE_LOAD] State load with positive predictor: outSamp=205b
[REQ_STATE_LOAD] State load with negative predictor: outSamp=a004
[REQ_STATE_LOAD] State load with zero predictor: outSamp=0001
[REQ_STATE_LOAD] Load priority test: outSamp=5569
[REQ_STATE_LOAD] PASSED
[REQ_DEQUANTIZATION] Testing dequantization...
FATAL: /work/runs/r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/testbench.sv:458: FAIL [REQ_DEQUANTIZATION]: outSamp mismatch for mag code           0. Expected 0000, got 0002
       Time: 360000 Scope: tb_ima_adpcm_dec.test_dequantization

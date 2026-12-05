### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing [REQ_ASYNC_RESET]...
  Reset with no enable: PASSED
  Reset with enable high: PASSED
  Reset with bitval high: PASSED
Testing [REQ_ENABLE_GATING]...
  Disabled with bitval zero: PASSED
  Disabled with bitval one: PASSED
  Disabled with nonzero CRC: PASSED
Testing [REQ_FEEDBACK_COMPUTATION]...
  MSB=0, BITVAL=0: PASSED
  MSB=0, BITVAL=1: PASSED
FATAL: /work/runs/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece/crc_7__seed0/iterations/iter_1/testbench.sv:186: [REQ_FEEDBACK_COMPUTATION] FAIL: Could not set MSB to 1
       Time: 281000 Scope: tb_CRC_7.$unm_blk_12

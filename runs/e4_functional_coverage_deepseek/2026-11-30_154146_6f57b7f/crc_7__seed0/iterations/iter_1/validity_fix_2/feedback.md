### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing [REQ_ASYNC_RESET]...
  [REQ_ASYNC_RESET] reset_asserted: PASS
  [REQ_ASYNC_RESET] reset_asserted_with_enable: PASS
  [REQ_ASYNC_RESET] reset_asserted_with_bitval: PASS
Testing [REQ_ENABLE_GATING]...
  [REQ_ENABLE_GATING] disabled_with_bitval_zero: PASS
  [REQ_ENABLE_GATING] disabled_with_bitval_one: PASS
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e4_functional_coverage_deepseek/2026-11-30_154146_6f57b7f/crc_7__seed0/iterations/iter_1/testbench.sv:59: [REQ_ENABLE_GATING] disabled_with_nonzero_crc FAIL: Expected CRC = 0001001, Actual CRC = 0011011
       Time: 171000  Scope: tb_CRC_7.check_crc

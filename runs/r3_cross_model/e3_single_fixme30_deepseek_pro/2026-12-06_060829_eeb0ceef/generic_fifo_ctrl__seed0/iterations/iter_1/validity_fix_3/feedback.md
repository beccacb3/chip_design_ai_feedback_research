### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting generic_fifo_ctrl testbench
============================================

--- [REQ_WRITE_CONTROL] Write Control Tests ---
  Test: write_reset
    PASS: Write pointer cleared to zero after write reset
  Test: accepted_write
    PASS: Write pointer increments and mem_wen asserted on accepted writes
  Test: blocked_full_write
FATAL: /work/runs/r3_cross_model/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/testbench.sv:127: FAIL [REQ_WRITE_CONTROL][do_write]: mem_wen not asserted during write cycle
       Time: 680000 Scope: tb_generic_fifo_ctrl.do_write

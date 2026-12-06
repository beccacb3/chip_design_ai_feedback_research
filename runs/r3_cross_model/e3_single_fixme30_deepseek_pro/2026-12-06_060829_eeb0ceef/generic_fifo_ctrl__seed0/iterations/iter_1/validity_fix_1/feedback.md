### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting generic_fifo_ctrl testbench
============================================

--- [REQ_WRITE_CONTROL] Write Control Tests ---
  Test: write_reset
    PASS: Write pointer cleared to zero after write reset
  Test: accepted_write
FATAL: /work/runs/r3_cross_model/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/testbench.sv:200: FAIL [REQ_WRITE_CONTROL][accepted_write]: mem_wen not asserted during accepted write 0
       Time: 340000 Scope: tb_generic_fifo_ctrl.$ivl_for_loop1

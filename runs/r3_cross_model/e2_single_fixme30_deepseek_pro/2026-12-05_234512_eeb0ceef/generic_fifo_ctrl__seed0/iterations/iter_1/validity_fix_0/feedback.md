### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting generic_fifo_ctrl testbench
============================================

--- [REQ_WRITE_CONTROL] Write Reset Test ---
[REQ_WRITE_CONTROL] PASS: Write reset cleared write pointer

--- [REQ_READ_CONTROL] Read Reset Test ---
[REQ_READ_CONTROL] PASS: Read reset cleared read pointer

--- [REQ_WRITE_DOMAIN_CDC] Write Domain CDC Reset Test ---
[REQ_WRITE_DOMAIN_CDC] PASS: Write domain CDC reset verified

--- [REQ_READ_DOMAIN_CDC] Read Domain CDC Reset Test ---
[REQ_READ_DOMAIN_CDC] PASS: Read domain CDC reset verified

--- [REQ_WRITE_CONTROL] Accepted Write Test ---
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/testbench.sv:163: [REQ_WRITE_CONTROL] FAIL: Write address mismatch. Expected=0, Got=1
       Time: 496000 Scope: tb_generic_fifo_ctrl.check_write_operation

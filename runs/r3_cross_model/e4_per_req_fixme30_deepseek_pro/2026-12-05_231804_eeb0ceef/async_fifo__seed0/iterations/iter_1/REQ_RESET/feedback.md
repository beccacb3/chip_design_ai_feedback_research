### Requirement Group `[REQ_RESET]`
Requirement: Active-low resets initialize the respective domain pointers, synchronization registers and flags.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_RESET testbench
========================================
[REQ_RESET] Testing write reset behavior...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:104: FAIL: [REQ_RESET] full should be 0 after write reset release, got x
       Time: 85000 Scope: tb_REQ_RESET.check_write_reset

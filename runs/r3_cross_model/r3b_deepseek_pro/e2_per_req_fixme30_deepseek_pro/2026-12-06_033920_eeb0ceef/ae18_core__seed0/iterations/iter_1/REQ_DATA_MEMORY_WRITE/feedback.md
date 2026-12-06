### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
TEST: write_to_wreg - Writing to WREG via MOVLW
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:263: FAIL: [REQ_DATA_MEMORY_WRITE] Timeout waiting for writes. Expected: 1, Got: 0
       Time: 655000 Scope: tb_REQ_DATA_MEMORY_WRITE.wait_for_writes

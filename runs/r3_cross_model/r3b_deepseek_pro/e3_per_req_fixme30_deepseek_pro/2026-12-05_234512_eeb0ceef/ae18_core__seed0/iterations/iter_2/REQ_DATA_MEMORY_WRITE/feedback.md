### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== REQ_DATA_MEMORY_WRITE Testbench ===
Test 1: write_to_wreg
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:153: FAIL: [REQ_DATA_MEMORY_WRITE] write_to_wreg: WREG value at 0xFFE8: addr=0xfe8, got=0x0, expected=0x55
       Time: 365000 Scope: tb_REQ_DATA_MEMORY_WRITE.check_d_mem

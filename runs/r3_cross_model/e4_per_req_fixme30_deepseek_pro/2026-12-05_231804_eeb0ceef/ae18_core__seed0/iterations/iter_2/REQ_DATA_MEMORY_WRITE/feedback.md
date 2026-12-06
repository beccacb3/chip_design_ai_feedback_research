### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_DATA_MEMORY_WRITE tests...
Running test_write_to_wreg...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:150: FAIL: [REQ_DATA_MEMORY_WRITE] Data memory mismatch at address 0xfe8: got 0x0, expected 0x55
       Time: 160000 Scope: tb_REQ_DATA_MEMORY_WRITE.check_dmem_addr

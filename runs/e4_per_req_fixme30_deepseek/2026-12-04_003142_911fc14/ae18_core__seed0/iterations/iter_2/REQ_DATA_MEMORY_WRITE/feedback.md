### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_to_file...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:87: FAIL: [REQ_DATA_MEMORY_WRITE] Timeout waiting for instruction fetch
       Time: 10115000 Scope: tb_REQ_DATA_MEMORY_WRITE.wait_for_instruction_fetch

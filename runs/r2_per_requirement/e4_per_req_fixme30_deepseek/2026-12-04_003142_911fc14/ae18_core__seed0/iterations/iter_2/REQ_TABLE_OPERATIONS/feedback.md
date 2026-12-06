### Requirement Group `[REQ_TABLE_OPERATIONS]`
Requirement: The core supports table read and write operations to instruction memory. Table operations can read or write bytes, with optional increment or decrement of the table pointer. The table pointer can be pre-incremented or post-incremented/decremented. The table latch holds the data being transferred.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:155: FAIL: [REQ_TABLE_OPERATIONS] Timeout waiting for instruction fetch
       Time: 1055000 Scope: tb_REQ_TABLE_OPERATIONS.wait_for_fetch

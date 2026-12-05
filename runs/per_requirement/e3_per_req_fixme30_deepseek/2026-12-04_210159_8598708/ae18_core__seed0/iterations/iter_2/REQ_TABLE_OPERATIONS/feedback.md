### Requirement Group `[REQ_TABLE_OPERATIONS]`
Requirement: The core supports table read and write operations to instruction memory. Table operations can read or write bytes, with optional increment or decrement of the table pointer. The table pointer can be pre-incremented or post-incremented/decremented. The table latch holds the data being transferred.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing table_read...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:184: FAIL: [REQ_TABLE_OPERATIONS] table_read: TABLAT mismatch. Expected 12, got 00
       Time: 455000 Scope: tb_REQ_TABLE_OPERATIONS.test_table_read

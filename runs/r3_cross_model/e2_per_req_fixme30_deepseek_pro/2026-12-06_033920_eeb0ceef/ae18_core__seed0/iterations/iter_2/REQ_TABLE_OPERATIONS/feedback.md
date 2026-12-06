### Requirement Group `[REQ_TABLE_OPERATIONS]`
Requirement: The core supports table read and write operations to instruction memory. Table operations can read or write bytes, with optional increment or decrement of the table pointer. The table pointer can be pre-incremented or post-incremented/decremented. The table latch holds the data being transferred.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_TABLE_OPERATIONS tests...
Test 1: table_read
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:157: FAIL: [REQ_TABLE_OPERATIONS] table_read low byte: TABLAT mismatch. Expected cd, got e6
       Time: 145000 Scope: tb_REQ_TABLE_OPERATIONS.check_tablat_via_dut

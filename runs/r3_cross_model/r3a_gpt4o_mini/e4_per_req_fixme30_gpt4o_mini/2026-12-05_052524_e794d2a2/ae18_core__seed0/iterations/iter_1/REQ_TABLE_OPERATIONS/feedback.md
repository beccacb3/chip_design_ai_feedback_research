### Requirement Group `[REQ_TABLE_OPERATIONS]`
Requirement: The core supports table read and write operations to instruction memory. Table operations can read or write bytes, with optional increment or decrement of the table pointer. The table pointer can be pre-incremented or post-incremented/decremented. The table latch holds the data being transferred.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_TABLE_OPERATIONS.sv:254: FAIL: [REQ_TABLE_OPERATIONS] Pointer increment failed. Expected: 0000ffec, Got: 0ffeb
       Time: 90000 Scope: tb_REQ_TABLE_OPERATIONS.check_pointer_increment

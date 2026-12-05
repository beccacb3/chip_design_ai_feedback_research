### Requirement Group `[REQ_POINTER_WRAPAROUND]`
Requirement: Convert pointers between binary and Gray code and calculate occupancy correctly across wraparound.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_count_normal...
Testing write_count_wrapped...
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:160: FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: First read data mismatch. Expected=0xA5, Got=0x5a
       Time: 182000 Scope: tb_REQ_POINTER_WRAPAROUND

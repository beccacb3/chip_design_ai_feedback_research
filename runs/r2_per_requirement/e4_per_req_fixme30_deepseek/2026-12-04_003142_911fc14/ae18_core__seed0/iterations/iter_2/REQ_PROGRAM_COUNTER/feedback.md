### Requirement Group `[REQ_PROGRAM_COUNTER]`
Requirement: The core updates the program counter based on the instruction type. The next PC can be incremented, set to a branch target, call target, return address, interrupt vector, or reset vector. The PC is also writable via the PCL special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_PROGRAM_COUNTER tests...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:107: FAIL: [REQ_PROGRAM_COUNTER] Timeout waiting for instruction fetch
       Time: 1075000 Scope: tb_REQ_PROGRAM_COUNTER.wait_fetch

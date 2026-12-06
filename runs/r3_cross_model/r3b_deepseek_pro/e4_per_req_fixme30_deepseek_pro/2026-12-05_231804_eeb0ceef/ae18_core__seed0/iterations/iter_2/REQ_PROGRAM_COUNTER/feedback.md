### Requirement Group `[REQ_PROGRAM_COUNTER]`
Requirement: The core updates the program counter based on the instruction type. The next PC can be incremented, set to a branch target, call target, return address, interrupt vector, or reset vector. The PC is also writable via the PCL special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_PROGRAM_COUNTER Testbench
========================================
[TEST] PC Reset
[PASS] PC Reset verified
[TEST] PC Increment
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:203: FAIL: [REQ_PROGRAM_COUNTER] wait_fetch timeout waiting for iwb_stb_o
       Time: 10300000 Scope: tb_REQ_PROGRAM_COUNTER.wait_fetch

### Requirement Group `[REQ_PROGRAM_COUNTER]`
Requirement: The core updates the program counter based on the instruction type. The next PC can be incremented, set to a branch target, call target, return address, interrupt vector, or reset vector. The PC is also writable via the PCL special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:109: FAIL: [REQ_PROGRAM_COUNTER] pc_increment: PC mismatch. Expected 00001, got 00000
       Time: 40000 Scope: tb_REQ_PROGRAM_COUNTER.check_pc

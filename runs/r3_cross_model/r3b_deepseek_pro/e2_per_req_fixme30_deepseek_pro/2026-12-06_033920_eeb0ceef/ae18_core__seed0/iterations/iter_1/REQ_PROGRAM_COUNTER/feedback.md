### Requirement Group `[REQ_PROGRAM_COUNTER]`
Requirement: The core updates the program counter based on the instruction type. The next PC can be incremented, set to a branch target, call target, return address, interrupt vector, or reset vector. The PC is also writable via the PCL special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Starting REQ_PROGRAM_COUNTER Tests ===
  Test: PC Reset
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:237: FAIL: [REQ_PROGRAM_COUNTER] pc_reset - No instruction fetch detected within timeout
       Time: 565000 Scope: tb_REQ_PROGRAM_COUNTER.check_pc_fetch

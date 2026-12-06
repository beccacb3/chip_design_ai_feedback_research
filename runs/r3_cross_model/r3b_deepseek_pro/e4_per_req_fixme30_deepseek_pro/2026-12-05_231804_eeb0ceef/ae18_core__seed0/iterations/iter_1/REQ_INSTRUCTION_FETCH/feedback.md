### Requirement Group `[REQ_INSTRUCTION_FETCH]`
Requirement: The core fetches instructions from instruction memory via the Wishbone bus. It drives the instruction address, strobe, and byte selects during the fetch sequence. The fetched data is latched into the instruction pipeline registers (rROMLAT, rIREG). The instruction fetch address is updated based on the current program counter or interrupt vector.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================================
Starting REQ_INSTRUCTION_FETCH testbench
============================================================
[TEST] fetch_q3: Normal instruction fetch sequence
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:467: FAIL: [REQ_INSTRUCTION_FETCH] Simulation timeout - tests did not complete
       Time: 1000000000 Scope: tb_REQ_INSTRUCTION_FETCH

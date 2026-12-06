### Requirement Group `[REQ_INSTRUCTION_FETCH]`
Requirement: The core fetches instructions from instruction memory via the Wishbone bus. It drives the instruction address, strobe, and byte selects during the fetch sequence. The fetched data is latched into the instruction pipeline registers (rROMLAT, rIREG). The instruction fetch address is updated based on the current program counter or interrupt vector.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:96: FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect fetched instruction
       Time: 25000 Scope: tb_REQ_INSTRUCTION_FETCH.fetch_q3

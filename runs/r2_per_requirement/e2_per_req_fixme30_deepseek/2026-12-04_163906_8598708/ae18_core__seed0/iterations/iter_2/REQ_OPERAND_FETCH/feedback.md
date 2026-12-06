### Requirement Group `[REQ_OPERAND_FETCH]`
Requirement: The core fetches operands for instruction execution. Operands can come from the working register, file registers (via data memory), immediate values, or bit masks. The effective address for file register access is computed based on the bank select register, sign extension, or literal address. The data memory bus is driven with the appropriate address and strobe for file register reads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_FETCH.sv:66: FAIL: [REQ_OPERAND_FETCH] Global timeout - simulation hung
       Time: 100000000 Scope: tb_REQ_OPERAND_FETCH

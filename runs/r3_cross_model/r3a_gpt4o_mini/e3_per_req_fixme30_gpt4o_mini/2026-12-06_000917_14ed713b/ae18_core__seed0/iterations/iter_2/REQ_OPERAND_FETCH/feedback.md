### Requirement Group `[REQ_OPERAND_FETCH]`
Requirement: The core fetches operands for instruction execution. Operands can come from the working register, file registers (via data memory), immediate values, or bit masks. The effective address for file register access is computed based on the bank select register, sign extension, or literal address. The data memory bus is driven with the appropriate address and strobe for file register reads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_FETCH.sv:92: FAIL: [REQ_OPERAND_FETCH] Operand fetch from file register failed
       Time: 45000 Scope: tb_REQ_OPERAND_FETCH.check_operand_from_file

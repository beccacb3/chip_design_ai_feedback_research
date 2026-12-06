### Requirement Group `[REQ_OPERAND_FETCH]`
Requirement: The core fetches operands for instruction execution. Operands can come from the working register, file registers (via data memory), immediate values, or bit masks. The effective address for file register access is computed based on the bank select register, sign extension, or literal address. The data memory bus is driven with the appropriate address and strobe for file register reads.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: operand_from_wreg
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_FETCH.sv:169: FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: Expected dwb_stb_o=1, addr=020, we=0 not observed within 20 cycles
       Time: 530000 Scope: tb_REQ_OPERAND_FETCH.check_dwb_access

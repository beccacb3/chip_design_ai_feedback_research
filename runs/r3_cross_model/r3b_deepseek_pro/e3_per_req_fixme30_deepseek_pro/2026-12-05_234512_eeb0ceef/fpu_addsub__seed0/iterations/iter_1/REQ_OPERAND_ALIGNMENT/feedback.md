### Requirement Group `[REQ_OPERAND_ALIGNMENT]`
Requirement: When the enable signal is asserted, the module must align the mantissas of the two operands
by shifting the smaller operand's mantissa right by the exponent difference. The hidden bit
must be included for normalized numbers, and bits shifted out must be tracked for rounding.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_no_alignment_shift...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:90: FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready signal
       Time: 1035000 Scope: tb_REQ_OPERAND_ALIGNMENT.wait_ready

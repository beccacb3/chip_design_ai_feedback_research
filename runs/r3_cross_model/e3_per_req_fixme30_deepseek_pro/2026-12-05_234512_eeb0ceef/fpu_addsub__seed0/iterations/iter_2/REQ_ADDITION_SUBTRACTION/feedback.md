### Requirement Group `[REQ_ADDITION_SUBTRACTION]`
Requirement: When the enable signal is asserted, the module must perform either addition or subtraction
of the aligned mantissas based on the propagated operation mode. The result must be stored
in the sum or diff registers, and the sign of the result must be determined based on the
comparison of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_ADDITION_SUBTRACTION testbench
==============================================
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:92: FAIL: [REQ_ADDITION_SUBTRACTION] Timeout waiting for ready signal after 2000 cycles
       Time: 20215000 Scope: tb_REQ_ADDITION_SUBTRACTION.wait_ready

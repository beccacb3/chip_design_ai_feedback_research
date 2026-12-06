### Requirement Group `[REQ_SIGN_EXTEND_IMMEDIATE]`
Requirement: The 17-bit sign-extended immediate value must be extended to a 32-bit value based
on its sign bit. If bit 16 is set, the upper 15 bits are filled with 1s; otherwise,
they are filled with 0s. This provides the correct sign-extended immediate for
the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_SIGN_EXTEND_IMMEDIATE.sv:227: FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Input=17'h00001, Expected=32'h00000001, Got=32'h00000000
       Time: 35000 Scope: tb_REQ_SIGN_EXTEND_IMMEDIATE.check_sign_extend

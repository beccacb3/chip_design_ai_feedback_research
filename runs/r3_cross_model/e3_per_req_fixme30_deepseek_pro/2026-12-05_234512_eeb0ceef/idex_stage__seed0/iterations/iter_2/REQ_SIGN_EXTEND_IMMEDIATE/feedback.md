### Requirement Group `[REQ_SIGN_EXTEND_IMMEDIATE]`
Requirement: The 17-bit sign-extended immediate value must be extended to a 32-bit value based
on its sign bit. If bit 16 is set, the upper 15 bits are filled with 1s; otherwise,
they are filled with 0s. This provides the correct sign-extended immediate for
the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_SIGN_EXTEND_IMMEDIATE.sv:232: FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate_small: input=0x00001, expected=0x00000001, got=0x00000000
       Time: 35000 Scope: tb_REQ_SIGN_EXTEND_IMMEDIATE.test_sign_extend

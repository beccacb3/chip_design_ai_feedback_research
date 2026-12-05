### Requirement Group `[REQ_SIGN_EXTEND_IMMEDIATE]`
Requirement: The 17-bit sign-extended immediate value must be extended to a 32-bit value based
on its sign bit. If bit 16 is set, the upper 15 bits are filled with 1s; otherwise,
they are filled with 0s. This provides the correct sign-extended immediate for
the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_SIGN_EXTEND_IMMEDIATE.sv:230: FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Flush should reset sign-extended immediate to zero
       Time: 146000 Scope: tb_REQ_SIGN_EXTEND_IMMEDIATE

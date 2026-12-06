### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:212: FAIL: [REQ_MULTIPLY] Product mismatch. Expected: 12, Got: x
       Time: 30000 Scope: tb_REQ_MULTIPLY.check_product

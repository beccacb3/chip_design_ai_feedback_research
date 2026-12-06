### Requirement Group `[REQ_ROUNDING_MODES]`
Requirement: When the enable signal is asserted, the module must apply the rounding mode specified by the
rmode input. The supported modes are round-to-nearest-even (00), round-toward-zero (01),
round-toward-positive-infinity (10), and round-toward-negative-infinity (11). The rounding
logic must be applied to the sum or diff result based on the operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing round-to-nearest-even (rmode=00)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ROUNDING_MODES.sv:71: FAIL: [REQ_ROUNDING_MODES] Round nearest even: 1.0 + 2^-53 rounds to 1.0 (even): Expected 0x3ff0000000000000, got 0x4008000000000000
       Time: 300000 Scope: tb_REQ_ROUNDING_MODES.check_result

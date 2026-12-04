### Requirement Group `[REQ_ROUNDING_MODES]`
Requirement: When the enable signal is asserted, the module must apply the rounding mode specified by the
rmode input. The supported modes are round-to-nearest-even (00), round-toward-zero (01),
round-toward-positive-infinity (10), and round-toward-negative-infinity (11). The rounding
logic must be applied to the sum or diff result based on the operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_ROUNDING_MODES.sv:99: FAIL: [REQ_ROUNDING_MODES] Operation mismatch: opa=3ff0000000000000 opb=3fb999999999999a op=0 mode=01 expected=3ff199999999999a got=4008000000000000
       Time: 320000 Scope: tb_REQ_ROUNDING_MODES.check_operation

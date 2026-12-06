### Requirement Group `[REQ_ROUNDING_MODES]`
Requirement: When the enable signal is asserted, the module must apply the rounding mode specified by the
rmode input. The supported modes are round-to-nearest-even (00), round-toward-zero (01),
round-toward-positive-infinity (10), and round-toward-negative-infinity (11). The rounding
logic must be applied to the sum or diff result based on the operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing round-to-nearest-even (00)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_ROUNDING_MODES.sv:140: FAIL: [REQ_ROUNDING_MODES] rne_add_simple: opa=3ff0000000000000 opb=4000000000000000 op=0 rm=00 expected=4008000000000000 got=xxxxxxxxxxxxxxxx
       Time: 35000 Scope: tb_REQ_ROUNDING_MODES.check_operation

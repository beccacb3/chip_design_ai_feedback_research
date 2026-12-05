### Requirement Group `[REQ_YEAR_BCD_VALIDATION]`
Requirement: The year register is validated on every clock cycle. If any BCD digit (ones, tens, or hundreds) is greater than 9, that digit is reset to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_BCD_VALIDATION.sv:144: FAIL: [REQ_YEAR_BCD_VALIDATION] Unexpected ack without cycle
       Time: 45000 Scope: tb_REQ_YEAR_BCD_VALIDATION

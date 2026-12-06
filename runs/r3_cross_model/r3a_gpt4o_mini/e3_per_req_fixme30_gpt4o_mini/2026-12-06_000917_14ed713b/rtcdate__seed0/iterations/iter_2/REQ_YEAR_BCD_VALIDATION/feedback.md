### Requirement Group `[REQ_YEAR_BCD_VALIDATION]`
Requirement: The year register is validated on every clock cycle. If any BCD digit (ones, tens, or hundreds) is greater than 9, that digit is reset to 0.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_BCD_VALIDATION.sv:77: error: can not select part of scalar: hundreds
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_BCD_VALIDATION.sv:77: error: can not select part of scalar: tens
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_BCD_VALIDATION.sv:77: error: can not select part of scalar: ones
3 error(s) during elaboration.

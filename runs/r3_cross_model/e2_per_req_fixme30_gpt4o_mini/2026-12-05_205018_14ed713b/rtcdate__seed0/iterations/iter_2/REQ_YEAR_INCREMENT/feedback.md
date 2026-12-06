### Requirement Group `[REQ_YEAR_INCREMENT]`
Requirement: On each i_ppd pulse, if the current day is the last day of the year (December 31), the year register increments by one. The year is represented as four BCD digits (r_year[3:0] is the ones digit, r_year[7:4] is the tens digit, r_year[11:8] is the hundreds digit, r_year[13:12] is the thousands digit). When a digit is 9, incrementing wraps it to 0 and carries to the next higher digit.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_INCREMENT.sv:57: warning: task definition for "test_year_increment" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_INCREMENT.sv:83: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_INCREMENT.sv:98: warning: task definition for "trigger_ppd" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_INCREMENT.sv:113: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_INCREMENT.sv:113: Syntax in assignment statement l-value.

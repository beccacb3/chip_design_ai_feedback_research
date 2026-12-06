### Requirement Group `[REQ_LEAP_YEAR_CALCULATION]`
Requirement: The is_leap_year flag is computed from the year register. A year is a leap year if it is divisible by 4, and either not a century year (not divisible by 100) or a four-century year (divisible by 400). The intermediate flags year_divisible_by_four, century_year, and four_century_year are used in this calculation.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:78: error: o_wb_data is not a valid l-value in tb_REQ_LEAP_YEAR_CALCULATION.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:12:      : o_wb_data is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:78: error: I give up on task port 1 expression: o_wb_data
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:89: error: o_wb_data is not a valid l-value in tb_REQ_LEAP_YEAR_CALCULATION.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:12:      : o_wb_data is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:89: error: I give up on task port 1 expression: o_wb_data
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:100: error: o_wb_data is not a valid l-value in tb_REQ_LEAP_YEAR_CALCULATION.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:12:      : o_wb_data is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:100: error: I give up on task port 1 expression: o_wb_data
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:111: error: o_wb_data is not a valid l-value in tb_REQ_LEAP_YEAR_CALCULATION.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:12:      : o_wb_data is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:111: error: I give up on task port 1 expression: o_wb_data
4 error(s) during elaboration.

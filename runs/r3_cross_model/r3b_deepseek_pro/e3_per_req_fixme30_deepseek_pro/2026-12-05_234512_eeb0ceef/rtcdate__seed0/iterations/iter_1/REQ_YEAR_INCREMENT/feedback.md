### Requirement Group `[REQ_YEAR_INCREMENT]`
Requirement: On each i_ppd pulse, if the current day is the last day of the year (December 31), the year register increments by one. The year is represented as four BCD digits (r_year[3:0] is the ones digit, r_year[7:4] is the tens digit, r_year[11:8] is the hundreds digit, r_year[13:12] is the thousands digit). When a digit is 9, incrementing wraps it to 0 and carries to the next higher digit.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:47: warning: task definition for "pulse_ppd" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:88: warning: task definition for "test_year_ones_increment" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:100: warning: task definition for "test_year_tens_increment" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:110: warning: task definition for "test_year_hundreds_increment" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:120: warning: task definition for "test_year_thousands_increment" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:130: warning: task definition for "test_no_year_increment_feb28" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:140: warning: task definition for "test_no_year_increment_feb29" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:150: warning: task definition for "test_year_increment_dec31_leap" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:160: warning: task definition for "test_year_increment_dec31_century" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:170: warning: task definition for "test_year_increment_dec31_400leap" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:180: warning: task definition for "test_multiple_year_increments" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:194: warning: task definition for "test_bcd_carry_chain" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:204: warning: task definition for "test_no_year_increment_midyear" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:214: warning: task definition for "test_no_year_increment_dec30" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:72: error: Functions cannot enable/call tasks.
1 error(s) during elaboration.

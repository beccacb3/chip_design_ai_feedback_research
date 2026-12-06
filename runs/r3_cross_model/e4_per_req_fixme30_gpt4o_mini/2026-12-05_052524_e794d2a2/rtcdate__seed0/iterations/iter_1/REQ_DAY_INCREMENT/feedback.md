### Requirement Group `[REQ_DAY_INCREMENT]`
Requirement: On each i_ppd pulse, the day register increments by one. If the current day is the last day of the month, the day resets to 1. The day is represented as two BCD digits (r_day[3:0] is the ones digit, r_day[5:4] is the tens digit). When the ones digit is 9, incrementing wraps it to 0 and increments the tens digit.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:91: error: Could not find variable ``i_ppD'' in ``tb_REQ_DAY_INCREMENT.test_day_tens_increment''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:96: error: Could not find variable ``i_ppD'' in ``tb_REQ_DAY_INCREMENT.test_day_tens_increment''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:101: error: Could not find variable ``i_ppD'' in ``tb_REQ_DAY_INCREMENT.test_day_tens_increment''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:116: error: Could not find variable ``i_ppD'' in ``tb_REQ_DAY_INCREMENT.test_last_day_reset''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:71: error: Could not find variable ``i_ppD'' in ``tb_REQ_DAY_INCREMENT.test_normal_day_increment''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:76: error: Could not find variable ``i_ppD'' in ``tb_REQ_DAY_INCREMENT.test_normal_day_increment''
6 error(s) during elaboration.

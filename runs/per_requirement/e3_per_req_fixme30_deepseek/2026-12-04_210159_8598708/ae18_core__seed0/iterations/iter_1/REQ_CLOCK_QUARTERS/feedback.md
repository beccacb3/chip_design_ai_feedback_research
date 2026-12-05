### Requirement Group `[REQ_CLOCK_QUARTERS]`
Requirement: The core generates four clock quarters (Q0-Q3) for sequencing operations. The quarter counter advances when the Wishbone buses are synchronized and the core is not in sleep mode. The quarter clock is used to enable different pipeline stages.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:78: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:105: warning: task definition for "check_quarter_sequence" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:126: warning: task definition for "test_quarter_advance_enabled" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:141: warning: task definition for "test_quarter_bus_stall" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:174: warning: task definition for "test_quarter_sleep_stall" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:197: warning: task definition for "test_quarter_q0" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:210: warning: task definition for "test_quarter_q1" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:224: warning: task definition for "test_quarter_q2" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:238: warning: task definition for "test_quarter_q3" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:219: error: Unable to bind wire/reg/memory `dut.rIR' in `tb_REQ_CLOCK_QUARTERS.test_quarter_q1'
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:219: error: Unable to elaborate condition expression.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:68: error: Unable to bind wire/reg/memory `dut.rQ' in `tb_REQ_CLOCK_QUARTERS'
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:68: error: Unable to elaborate r-value: dut.rQ
4 error(s) during elaboration.

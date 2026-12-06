### Requirement Group `[REQ_CLOCK_QUARTERS]`
Requirement: The core generates four clock quarters (Q0-Q3) for sequencing operations. The quarter counter advances when the Wishbone buses are synchronized and the core is not in sleep mode. The quarter clock is used to enable different pipeline stages.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:68: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:91: warning: task definition for "check_quarter_advance_enabled" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:140: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:140: error: malformed statement
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:122: warning: task definition for "check_quarter_bus_stall" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:187: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:187: error: malformed statement
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:165: warning: task definition for "check_quarter_sleep_stall" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:209: warning: task definition for "check_quarter_q0" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:237: warning: task definition for "check_quarter_q1" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:262: warning: task definition for "check_quarter_q2" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_QUARTERS.sv:287: warning: task definition for "check_quarter_q3" has an empty port declaration list!

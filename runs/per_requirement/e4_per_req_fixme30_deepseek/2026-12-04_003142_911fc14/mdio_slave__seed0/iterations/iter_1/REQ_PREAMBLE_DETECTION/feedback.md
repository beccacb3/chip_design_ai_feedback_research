### Requirement Group `[REQ_PREAMBLE_DETECTION]`
Requirement: The module must detect the MDIO frame preamble and start sequence. The preamble consists of 32 consecutive 1s on the 
MDIO line, followed by a start-of-frame pattern (01). The state machine tracks the preamble using the mdio_run register 
and the cnt_32 counter. The module must only proceed to the address phase after successfully detecting the complete 
preamble and start pattern.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:52: warning: task definition for "send_preamble" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:59: warning: task definition for "send_start" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:96: warning: task definition for "release_mdio" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:104: warning: task definition for "check_no_response" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:115: warning: task definition for "check_read_start" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:126: warning: task definition for "check_write_start" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:137: warning: task definition for "check_no_operation" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:33: error: Unresolved net/uwire mdio cannot have multiple drivers.
1 error(s) during elaboration.

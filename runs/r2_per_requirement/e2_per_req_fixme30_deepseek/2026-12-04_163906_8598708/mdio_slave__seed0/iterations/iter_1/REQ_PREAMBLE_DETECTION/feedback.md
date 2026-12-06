### Requirement Group `[REQ_PREAMBLE_DETECTION]`
Requirement: The module must detect the MDIO frame preamble and start sequence. The preamble consists of 32 consecutive 1s on the 
MDIO line, followed by a start-of-frame pattern (01). The state machine tracks the preamble using the mdio_run register 
and the cnt_32 counter. The module must only proceed to the address phase after successfully detecting the complete 
preamble and start pattern.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:53: warning: task definition for "send_preamble" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:60: warning: task definition for "send_start" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:105: warning: task definition for "release_mdio" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:114: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:127: warning: task definition for "test_preamble_start" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:149: warning: task definition for "test_preamble_ones" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:171: warning: task definition for "test_start_bit_zero" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:192: warning: task definition for "test_start_bit_one" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:213: warning: task definition for "test_opcode_first_bit" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:234: warning: task definition for "test_opcode_second_bit" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:255: warning: task definition for "test_preamble_complete" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:273: warning: task definition for "test_interrupted_preamble" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:295: warning: task definition for "test_invalid_second_start_bit" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:315: warning: task definition for "test_write_opcode_first_bit" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:335: warning: task definition for "test_write_opcode_second_bit" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:355: warning: task definition for "test_invalid_read_opcode" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:375: warning: task definition for "test_invalid_write_opcode" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:33: error: Unresolved net/uwire mdio cannot have multiple drivers.
1 error(s) during elaboration.

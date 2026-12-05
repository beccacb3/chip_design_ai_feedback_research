### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:44: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:55: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:79: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:177: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:177: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:201: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:201: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:224: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:224: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:245: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:245: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:268: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:268: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:292: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:292: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:316: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:316: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:340: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:340: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:364: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:364: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:388: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:388: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:411: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:411: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:444: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:444: error: Syntax error in task arguments.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:445: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:445: error: Syntax error in task arguments.

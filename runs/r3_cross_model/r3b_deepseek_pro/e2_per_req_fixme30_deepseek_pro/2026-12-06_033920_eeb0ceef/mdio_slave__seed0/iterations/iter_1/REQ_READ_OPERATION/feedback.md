### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:50: warning: task definition for "release_mdio" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:113: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:210: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:210: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:229: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:229: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:234: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:234: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:271: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:271: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:285: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:285: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:289: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:289: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:309: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:309: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:322: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:322: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:326: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:326: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:459: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:459: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:463: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:463: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:547: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:547: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:560: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:560: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:564: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:564: error: Syntax error in task arguments.

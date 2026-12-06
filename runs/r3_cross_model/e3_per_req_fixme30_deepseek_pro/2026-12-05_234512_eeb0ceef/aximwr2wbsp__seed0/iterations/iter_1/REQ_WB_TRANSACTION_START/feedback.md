### Requirement Group `[REQ_WB_TRANSACTION_START]`
Requirement: When both the address and data FIFOs have entries available (ahead and
dhead differ from neck), the module must initiate a Wishbone write
transaction by asserting cyc and stb. The address, data, and byte
selects presented on the Wishbone bus are taken from the FIFO entries
at the neck pointer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:102: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:182: warning: task definition for "wait_wb_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:189: warning: task definition for "complete_wb_transaction" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:228: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:229: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:228: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:252: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:252: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:252: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:266: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:267: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:266: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:289: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:290: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:289: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:312: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:313: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:312: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:326: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:326: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:326: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:341: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:342: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:341: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:368: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:369: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:368: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:394: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:395: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:394: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:405: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:405: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:405: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:411: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:412: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:411: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:422: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:422: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:422: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:434: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:435: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:434: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:466: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:467: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:466: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:485: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:486: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:485: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:497: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:497: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_START.sv:497: error: malformed statement

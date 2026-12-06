### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:133: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.perform_write.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:134: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.perform_write.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:135: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.perform_write.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:136: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.perform_write.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:150: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.perform_write.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:151: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.perform_write.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
6 error(s) during elaboration.

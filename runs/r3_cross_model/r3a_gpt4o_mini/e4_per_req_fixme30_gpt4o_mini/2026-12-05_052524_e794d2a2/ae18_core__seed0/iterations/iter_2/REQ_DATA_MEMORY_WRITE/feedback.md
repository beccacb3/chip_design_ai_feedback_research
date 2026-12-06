### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:83: warning: task definition for "write_to_file" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:116: warning: task definition for "write_to_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:149: warning: task definition for "write_to_ext" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:182: warning: task definition for "data_bus_active" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:192: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:193: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:194: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:195: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:209: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:210: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:159: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:160: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:161: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:162: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:176: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:177: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:93: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:94: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:95: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:96: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:110: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:111: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:126: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:127: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:128: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:129: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:143: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:144: error: dut.dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
24 error(s) during elaboration.

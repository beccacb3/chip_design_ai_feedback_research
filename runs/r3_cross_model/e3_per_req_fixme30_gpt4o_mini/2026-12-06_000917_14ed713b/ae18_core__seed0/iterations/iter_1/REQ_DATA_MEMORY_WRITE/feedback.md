### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:158: error: dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:25:      : dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:159: error: dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:160: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:161: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:172: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:173: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.data_bus_active.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:134: error: dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:25:      : dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:135: error: dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:136: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:137: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:148: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:149: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_ext.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:86: error: dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:25:      : dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:87: error: dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:88: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:89: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:100: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:101: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_file.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:110: error: dwb_adr_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:25:      : dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:111: error: dwb_dat_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:26:      : dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:112: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:113: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:124: error: dwb_we_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:28:      : dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:125: error: dwb_stb_o is not a valid l-value in tb_REQ_DATA_MEMORY_WRITE.write_to_wreg.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:27:      : dwb_stb_o is declared here as wire.
24 error(s) during elaboration.

### Requirement Group `[REQ_DATA_MEMORY_WRITE]`
Requirement: The core writes results to data memory or special function registers via the data Wishbone bus. The data bus address, strobe, and write enable are driven during the write phase. The result is placed on the data output bus.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:74: sorry: Unpacked structs not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:97: warning: task definition for "init_signals" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:112: warning: task definition for "do_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:134: warning: task definition for "handle_iwb" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:150: warning: task definition for "handle_dwb" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:173: warning: task definition for "monitor_dwb_write" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:254: warning: task definition for "test_write_to_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:276: warning: task definition for "test_write_to_file" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:302: warning: task definition for "test_write_to_ext" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:332: warning: task definition for "test_data_bus_active" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:391: warning: task definition for "test_multiple_writes" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:428: warning: task definition for "test_write_to_sfr" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:465: warning: task definition for "test_write_indirect" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:504: warning: task definition for "test_write_preinc" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:545: warning: task definition for "test_write_postinc" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:584: warning: task definition for "test_write_postdec" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:623: warning: task definition for "test_write_plusw" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_MEMORY_WRITE.sv:661: warning: task definition for "test_no_spurious_writes" has an empty port declaration list!

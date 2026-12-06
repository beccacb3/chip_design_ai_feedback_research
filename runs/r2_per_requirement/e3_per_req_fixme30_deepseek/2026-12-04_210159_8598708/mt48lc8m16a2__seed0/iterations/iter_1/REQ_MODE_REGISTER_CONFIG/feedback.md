### Requirement Group `[REQ_MODE_REGISTER_CONFIG]`
Requirement: The mode register is loaded with the address bus value when a load mode register command
is issued and all banks are precharged. The loaded mode register determines burst length
(1, 2, 4, or 8), CAS latency (2 or 3), burst type (sequential or interleaved), and write
burst mode. This requirement verifies that the mode register is updated and that the
derived burst length, CAS latency, and write burst mode signals reflect the loaded value.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:50: warning: task definition for "initialize_signals" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:89: warning: task definition for "precharge_all" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:180: sorry: break statements not supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:190: warning: task definition for "test_load_mode_register_all_banks_precharged" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:204: warning: task definition for "test_burst_length_1" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:212: warning: task definition for "test_burst_length_2" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:220: warning: task definition for "test_burst_length_4" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:231: warning: Numeric constant truncated to 3 bits.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:228: warning: task definition for "test_burst_length_8" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:236: warning: task definition for "test_cas_latency_2" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:244: warning: task definition for "test_cas_latency_3" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:252: warning: task definition for "test_write_burst_mode_single" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:272: warning: task definition for "test_sequential_burst" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:283: warning: task definition for "test_interleaved_burst" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:293: warning: task definition for "test_write_burst_programmed" has an empty port declaration list!

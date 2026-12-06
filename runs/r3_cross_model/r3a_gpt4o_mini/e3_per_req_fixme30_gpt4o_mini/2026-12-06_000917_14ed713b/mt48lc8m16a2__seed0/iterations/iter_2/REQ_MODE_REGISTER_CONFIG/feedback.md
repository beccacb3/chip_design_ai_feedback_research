### Requirement Group `[REQ_MODE_REGISTER_CONFIG]`
Requirement: The mode register is loaded with the address bus value when a load mode register command
is issued and all banks are precharged. The loaded mode register determines burst length
(1, 2, 4, or 8), CAS latency (2 or 3), burst type (sequential or interleaved), and write
burst mode. This requirement verifies that the mode register is updated and that the
derived burst length, CAS latency, and write burst mode signals reflect the loaded value.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:74: warning: task definition for "load_mode_register_all_banks_precharged" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:95: warning: task definition for "precharge_all_banks" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:105: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:104: warning: task definition for "burst_length_configured" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:127: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:126: warning: task definition for "cas_latency_configured" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:147: warning: task definition for "write_burst_mode_configured" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:156: warning: task definition for "load_mode_register_with_write_burst_mode" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:167: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:166: warning: task definition for "burst_type_configured" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:177: syntax error
I give up.

### Requirement Group `[REQ_MODE_REGISTER_CONFIG]`
Requirement: The mode register is loaded with the address bus value when a load mode register command
is issued and all banks are precharged. The loaded mode register determines burst length
(1, 2, 4, or 8), CAS latency (2 or 3), burst type (sequential or interleaved), and write
burst mode. This requirement verifies that the mode register is updated and that the
derived burst length, CAS latency, and write burst mode signals reflect the loaded value.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:122: error: Unable to bind wire/reg/memory `dut.Burst_length' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:122: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:126: error: Unable to bind wire/reg/memory `dut.Burst_length' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:126: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:130: error: Unable to bind wire/reg/memory `dut.Burst_length' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:130: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:134: error: Unable to bind wire/reg/memory `dut.Burst_length' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:134: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:145: error: Unable to bind wire/reg/memory `dut.Cas_latency' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:145: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:149: error: Unable to bind wire/reg/memory `dut.Cas_latency' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:149: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:159: error: Unable to bind wire/reg/memory `dut.Burst_type' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:159: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:162: error: Unable to bind wire/reg/memory `dut.Burst_type' in `tb_REQ_MODE_REGISTER_CONFIG.check_mode_register'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:162: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:191: error: Dq Unable to assign to unresolved wires.
17 error(s) during elaboration.

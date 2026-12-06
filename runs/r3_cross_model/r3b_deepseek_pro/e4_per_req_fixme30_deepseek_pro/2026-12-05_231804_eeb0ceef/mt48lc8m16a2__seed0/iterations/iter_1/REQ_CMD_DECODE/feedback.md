### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:114: error: Unable to bind wire/reg/memory `dut.Activate_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:115: error: Unable to bind wire/reg/memory `dut.Auto_refresh_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:116: error: Unable to bind wire/reg/memory `dut.Burst_term_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:117: error: Unable to bind wire/reg/memory `dut.Lmr_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:118: error: Unable to bind wire/reg/memory `dut.Precharge_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:119: error: Unable to bind wire/reg/memory `dut.Read_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:120: error: Unable to bind wire/reg/memory `dut.Write_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:121: error: Unable to bind wire/reg/memory `dut.Nop_cmd' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:122: error: Unable to bind wire/reg/memory `dut.Chip_deselect' in `tb_REQ_CMD_DECODE.check_internal_commands'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:239: error: Unable to bind wire/reg/memory `dut.Activate_cmd' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:239: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:241: error: Unable to bind wire/reg/memory `dut.Chip_deselect' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:241: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:260: error: Unable to bind wire/reg/memory `dut.Activate_cmd' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:260: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:270: error: Unable to bind wire/reg/memory `dut.Activate_cmd' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:270: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:275: error: Unable to bind wire/reg/memory `dut.Nop_cmd' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:275: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:277: error: Unable to bind wire/reg/memory `dut.Activate_cmd' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:277: error: Unable to elaborate condition expression.
21 error(s) during elaboration.

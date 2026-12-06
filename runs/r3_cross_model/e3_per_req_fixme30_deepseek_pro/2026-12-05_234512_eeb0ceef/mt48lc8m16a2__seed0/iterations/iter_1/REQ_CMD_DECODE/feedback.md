### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:129: warning: task definition for "initialize_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:56: error: Unable to bind wire/reg/memory `dut.do_act' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:56: error: Unable to elaborate r-value: dut.do_act
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:57: error: Unable to bind wire/reg/memory `dut.do_read' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:57: error: Unable to elaborate r-value: dut.do_read
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:58: error: Unable to bind wire/reg/memory `dut.do_write' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:58: error: Unable to elaborate r-value: dut.do_write
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:59: error: Unable to bind wire/reg/memory `dut.do_precharge' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:59: error: Unable to elaborate r-value: dut.do_precharge
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:60: error: Unable to bind wire/reg/memory `dut.do_auto_refresh' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:60: error: Unable to elaborate r-value: dut.do_auto_refresh
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:61: error: Unable to bind wire/reg/memory `dut.do_load_mode' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:61: error: Unable to elaborate r-value: dut.do_load_mode
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:62: error: Unable to bind wire/reg/memory `dut.do_burst_terminate' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:62: error: Unable to elaborate r-value: dut.do_burst_terminate
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:63: error: Unable to bind wire/reg/memory `dut.do_nop' in `tb_REQ_CMD_DECODE'
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:63: error: Unable to elaborate r-value: dut.do_nop
16 error(s) during elaboration.

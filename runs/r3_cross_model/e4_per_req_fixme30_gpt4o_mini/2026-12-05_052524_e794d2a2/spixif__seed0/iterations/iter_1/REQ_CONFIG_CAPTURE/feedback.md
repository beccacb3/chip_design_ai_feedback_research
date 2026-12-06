### Requirement Group `[REQ_CONFIG_CAPTURE]`
Requirement: While the slave select signal SS is deasserted (high), the module must capture the configuration inputs: LSB for data direction, Mode for clock polarity/phase, and Rate for the clock divider. These captured values are used during the subsequent SPI transfer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:80: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:89: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:95: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:102: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:110: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:116: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:165: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:173: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:179: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:207: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:215: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:221: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:186: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:194: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:200: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:144: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:152: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:158: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:123: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:131: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:137: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:228: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:236: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:242: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
24 error(s) during elaboration.

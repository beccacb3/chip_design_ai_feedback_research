### Requirement Group `[REQ_CONFIG_CAPTURE]`
Requirement: While the slave select signal SS is deasserted (high), the module must capture the configuration inputs: LSB for data direction, Mode for clock polarity/phase, and Rate for the clock divider. These captured values are used during the subsequent SPI transfer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:87: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:95: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:110: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:118: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:179: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:187: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:225: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:233: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:202: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:210: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:156: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:164: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:133: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:141: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:248: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:256: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
16 error(s) during elaboration.

### Requirement Group `[REQ_CONFIG_CAPTURE]`
Requirement: While the slave select signal SS is deasserted (high), the module must capture the configuration inputs: LSB for data direction, Mode for clock polarity/phase, and Rate for the clock divider. These captured values are used during the subsequent SPI transfer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:80: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:87: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:89: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.config_capture_active.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:101: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:104: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:106: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.lsb_first_selected.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:171: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:174: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:176: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_one.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:143: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:146: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:148: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_three.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:185: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:188: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:190: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_two.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:129: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:132: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:134: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.mode_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:115: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:118: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:120: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.msb_first_selected.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:157: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:160: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:162: error: SS is not a valid l-value in tb_REQ_CONFIG_CAPTURE.rate_max.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:17:      : SS is declared here as wire.
24 error(s) during elaboration.

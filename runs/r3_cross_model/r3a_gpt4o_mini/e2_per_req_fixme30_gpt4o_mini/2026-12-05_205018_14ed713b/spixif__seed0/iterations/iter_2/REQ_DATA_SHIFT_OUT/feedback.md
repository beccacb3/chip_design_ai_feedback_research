### Requirement Group `[REQ_DATA_SHIFT_OUT]`
Requirement: The output shift register OSR shifts out data on the MOSI line. On each CE_OSR event, OSR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The MOSI output is driven from the appropriate bit of OSR while SS is asserted (low).


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:80: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.lsb_first_shift.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:91: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.lsb_first_shift.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:122: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_lsb_output.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:133: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_lsb_output.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:164: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_lsb_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:175: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_lsb_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:143: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_msb_output.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:154: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_msb_output.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:185: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_msb_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:196: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.mosi_msb_zero.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:101: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.msb_first_shift.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:112: error: SS is not a valid l-value in tb_REQ_DATA_SHIFT_OUT.msb_first_shift.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:17:      : SS is declared here as wire.
12 error(s) during elaboration.

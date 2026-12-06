### Requirement Group `[REQ_CONFIG_CAPTURE]`
Requirement: While the slave select signal SS is deasserted (high), the module must capture the configuration inputs: LSB for data direction, Mode for clock polarity/phase, and Rate for the clock divider. These captured values are used during the subsequent SPI transfer.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:34: error: reg SS; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:34: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CONFIG_CAPTURE.sv:34:      : Port 11 (SS) of SPIxIF is connected to SS
2 error(s) during elaboration.

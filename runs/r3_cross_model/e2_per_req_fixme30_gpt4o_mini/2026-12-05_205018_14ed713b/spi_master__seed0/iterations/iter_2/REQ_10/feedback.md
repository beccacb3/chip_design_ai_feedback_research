### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:82: error: data is not a valid l-value in tb_REQ_10.test_read_active.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:10:      : data is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:105: error: data is not a valid l-value in tb_REQ_10.test_read_inactive.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_10.sv:10:      : data is declared here as wire.
2 error(s) during elaboration.

### Requirement Group `[REQ_02]`
Requirement: When a write is requested and the input buffer is empty, the data is captured into the input buffer and the buffer-full flag is toggled, along with storing the prescaler value.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_02.sv:92: error: data is not a valid l-value in tb_REQ_02.test_write_when_empty.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_02.sv:10:      : data is declared here as wire.
1 error(s) during elaboration.

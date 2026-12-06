### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:72: error: data is not a valid l-value in tb_REQ_07.spi_transaction.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:10:      : data is declared here as wire.
1 error(s) during elaboration.

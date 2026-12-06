### Requirement Group `[REQ_08]`
Requirement: During busy state, on the opposite SPI clock phase, the next MOSI bit is driven from the shift register, and when the word length is complete, the received data is captured, slave select is deasserted if no more data, and the module returns to idle.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:72: error: data Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:74: error: ss is not a valid l-value in tb_REQ_08.$unm_blk_26.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:87: error: data Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:89: error: ss is not a valid l-value in tb_REQ_08.$unm_blk_26.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:102: error: data Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:104: error: ss is not a valid l-value in tb_REQ_08.$unm_blk_26.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:117: error: data Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:119: error: ss is not a valid l-value in tb_REQ_08.$unm_blk_26.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:130: error: ss is not a valid l-value in tb_REQ_08.$unm_blk_26.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:21:      : ss is declared here as wire.
9 error(s) during elaboration.

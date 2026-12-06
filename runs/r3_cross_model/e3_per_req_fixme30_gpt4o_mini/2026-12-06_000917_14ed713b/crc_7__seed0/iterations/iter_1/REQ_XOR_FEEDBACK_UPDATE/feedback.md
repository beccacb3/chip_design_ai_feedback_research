### Requirement Group `[REQ_XOR_FEEDBACK_UPDATE]`
Requirement: When RST is low and Enable is high, the feedback value inv is applied to
the CRC register: CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is
updated as inv. This conditional XOR implements the polynomial feedback
that determines the new CRC state based on the input bit and the previous
MSB.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:38: sorry: Subroutine ports with unpacked dimensions are not yet supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:41: error: Array expected_crc needs an array index here.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_XOR_FEEDBACK_UPDATE.sv:41: error: Unable to elaborate condition expression.
3 error(s) during elaboration.

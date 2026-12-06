### Requirement Group `[REQ_DATA_SHIFT_IN]`
Requirement: The input shift register ISR captures data from the MISO line. On each CE_ISR event, ISR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The received data is available on RD.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:34: error: reg SS; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:34: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:34:      : Port 11 (SS) of SPIxIF is connected to SS
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_IN.sv:56: error: FWE Unable to assign to unresolved wires.
3 error(s) during elaboration.

### Requirement Group `[REQ_DATA_SHIFT_OUT]`
Requirement: The output shift register OSR shifts out data on the MOSI line. On each CE_OSR event, OSR shifts right (LSB-first) or left (MSB-first) based on the direction flag Dir. The MOSI output is driven from the appropriate bit of OSR while SS is asserted (low).


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:76: warning: task definition for "lsb_first_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:93: warning: task definition for "msb_first_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:110: warning: task definition for "mosi_lsb_output" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:125: warning: task definition for "mosi_msb_output" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:140: warning: task definition for "mosi_lsb_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:157: warning: task definition for "mosi_msb_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_DATA_SHIFT_OUT.sv:55: error: FWE Unable to assign to unresolved wires.
1 error(s) during elaboration.

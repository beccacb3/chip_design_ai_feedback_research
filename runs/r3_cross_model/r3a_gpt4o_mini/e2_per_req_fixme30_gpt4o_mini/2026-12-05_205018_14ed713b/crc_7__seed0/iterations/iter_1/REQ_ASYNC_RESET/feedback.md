### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When RST is asserted high, the CRC register is asynchronously cleared to 0.
This reset takes priority over any enable or data processing behavior and
establishes the initial state for a new CRC computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:31: FAIL: [REQ_ASYNC_RESET] Expected CRC: 0000000, Got: 0001001
       Time: 40000 Scope: tb_REQ_ASYNC_RESET.check_crc_value

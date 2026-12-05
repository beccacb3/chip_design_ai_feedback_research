### Requirement Group `[REQ_ASYNC_RESET]`
Requirement: When RST is asserted high, the CRC register is asynchronously cleared to 0.
This reset takes priority over any enable or data processing behavior and
establishes the initial state for a new CRC computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/crc_7__seed0/iterations/iter_0/req_tbs/tb_REQ_ASYNC_RESET.sv:31: FAIL: [REQ_ASYNC_RESET] Expected CRC: 0000001, Got: 0001001
       Time: 20000 Scope: tb_REQ_ASYNC_RESET.check_crc_value

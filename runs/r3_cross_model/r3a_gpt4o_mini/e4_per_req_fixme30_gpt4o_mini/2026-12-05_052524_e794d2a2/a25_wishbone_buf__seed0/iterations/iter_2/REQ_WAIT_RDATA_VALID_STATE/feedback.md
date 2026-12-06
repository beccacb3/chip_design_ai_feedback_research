### Requirement Group `[REQ_WAIT_RDATA_VALID_STATE]`
Requirement: The wait for read data valid flag is set when a valid read request is accepted by the
bus, indicating the module is waiting for the read data to return. It is cleared when
read data becomes valid, allowing subsequent requests to proceed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_WAIT_RDATA_VALID_STATE.sv:90: FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_valid_r should be set after read request accepted.
       Time: 35000 Scope: tb_REQ_WAIT_RDATA_VALID_STATE

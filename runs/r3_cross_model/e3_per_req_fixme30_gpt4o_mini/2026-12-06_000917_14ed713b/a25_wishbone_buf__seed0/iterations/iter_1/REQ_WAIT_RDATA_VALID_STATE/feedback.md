### Requirement Group `[REQ_WAIT_RDATA_VALID_STATE]`
Requirement: The wait for read data valid flag is set when a valid read request is accepted by the
bus, indicating the module is waiting for the read data to return. It is cleared when
read data becomes valid, allowing subsequent requests to proceed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_RDATA_VALID_STATE.sv:95: FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_valid not cleared after read data valid
       Time: 45000 Scope: tb_REQ_WAIT_RDATA_VALID_STATE

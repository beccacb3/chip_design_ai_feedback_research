### Requirement Group `[REQ_WAIT_RDATA_VALID_STATE]`
Requirement: The wait for read data valid flag is set when a valid read request is accepted by the
bus, indicating the module is waiting for the read data to return. It is cleared when
read data becomes valid, allowing subsequent requests to proceed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: wait_rdata_set
  wait_rdata_set: PASSED
Test: wait_rdata_clear
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_WAIT_RDATA_VALID_STATE.sv:153: FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear: Expected o_rdata to match driven rdata.
       Time: 106000 Scope: tb_REQ_WAIT_RDATA_VALID_STATE

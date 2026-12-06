### Requirement Group `[REQ_WAIT_RDATA_VALID_STATE]`
Requirement: The wait for read data valid flag is set when a valid read request is accepted by the
bus, indicating the module is waiting for the read data to return. It is cleared when
read data becomes valid, allowing subsequent requests to proceed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting Test 1: wait_rdata_set
Test 1 PASSED: wait_rdata_set verified
Starting Test 2: wait_rdata_clear
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_WAIT_RDATA_VALID_STATE.sv:182: FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack to be high for write request after read data received
       Time: 85000 Scope: tb_REQ_WAIT_RDATA_VALID_STATE

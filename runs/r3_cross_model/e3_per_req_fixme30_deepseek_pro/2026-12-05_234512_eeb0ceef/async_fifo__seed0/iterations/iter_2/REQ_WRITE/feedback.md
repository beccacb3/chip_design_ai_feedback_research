### Requirement Group `[REQ_WRITE]`
Requirement: A legal enabled write stores data and advances the write pointer; disabled writes retain the pointer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_WRITE tests
==============================================
Test 1: write_zero - Write zero value to FIFO
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE.sv:278: FAIL: [REQ_WRITE] write_zero: Read data mismatch. Expected 00, got xx
       Time: 252000 Scope: tb_REQ_WRITE.verify_read_data

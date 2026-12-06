### Requirement Group `[REQ_WRITE_REQUEST_BUFFERING]`
Requirement: Buffers eligible incoming requests when the buffer has capacity and the push condition is satisfied. Both read and write requests can be buffered. Request fields are stored at the write pointer, which toggles on a push.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: write_request_with_buffer_space
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:99: FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not asserted for write request with buffer space
       Time: 16000 Scope: tb_REQ_WRITE_REQUEST_BUFFERING

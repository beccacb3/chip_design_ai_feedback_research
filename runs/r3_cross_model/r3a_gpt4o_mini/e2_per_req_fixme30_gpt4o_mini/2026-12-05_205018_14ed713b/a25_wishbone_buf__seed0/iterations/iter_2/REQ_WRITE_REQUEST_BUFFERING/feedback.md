### Requirement Group `[REQ_WRITE_REQUEST_BUFFERING]`
Requirement: Buffers eligible incoming requests when the buffer has capacity and the push condition is satisfied. Both read and write requests can be buffered. Request fields are stored at the write pointer, which toggles on a push.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:94: FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not acknowledged when buffer has space.
       Time: 25000 Scope: tb_REQ_WRITE_REQUEST_BUFFERING.test_write_request_with_buffer_space

### Requirement Group `[REQ_WRITE_REQUEST_BUFFERING]`
Requirement: Buffers eligible incoming requests when the buffer has capacity and the push condition is satisfied. Both read and write requests can be buffered. Request fields are stored at the write pointer, which toggles on a push.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: write_request_with_buffer_space
Test 2: write_request_buffer_one_slot
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:86: FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot_1: wbuf_used_r mismatch, expected 1 got 2
       Time: 70000 Scope: tb_REQ_WRITE_REQUEST_BUFFERING.check_buffer_state

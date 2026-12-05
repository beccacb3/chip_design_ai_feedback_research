### Requirement Group `[REQ_VALID_OUTPUT_CONTROL]`
Requirement: The valid output is asserted when there is a buffered request or a new request, and the
module is not waiting for read data to become valid. This indicates that the current
output represents a valid request that should be processed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_VALID_OUTPUT_CONTROL tests
  Running test: valid_with_buffered
  Running test: valid_with_new_request
  Running test: valid_suppressed_waiting_rdata
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_VALID_OUTPUT_CONTROL.sv:97: FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata - after read, buffered write: o_valid = 0, expected 1
       Time: 327000 Scope: tb_REQ_VALID_OUTPUT_CONTROL.check_valid

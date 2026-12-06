### Requirement Group `[REQ_WRITE_REQUEST_BUFFERING]`
Requirement: Buffers eligible incoming requests when the buffer has capacity and the push condition is satisfied. Both read and write requests can be buffered. Request fields are stored at the write pointer, which toggles on a push.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:45: sorry: Unpacked structs not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:61: warning: task definition for "reset_expected" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:79: warning: task definition for "drive_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:91: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:98: warning: task definition for "check_outputs" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:156: warning: task definition for "test_write_request_with_buffer_space" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:195: warning: task definition for "test_write_request_buffer_one_slot" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:251: warning: task definition for "test_write_request_buffer_full" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:303: warning: task definition for "test_buffered_read_request" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_REQUEST_BUFFERING.sv:341: warning: task definition for "test_buffered_write_request" has an empty port declaration list!

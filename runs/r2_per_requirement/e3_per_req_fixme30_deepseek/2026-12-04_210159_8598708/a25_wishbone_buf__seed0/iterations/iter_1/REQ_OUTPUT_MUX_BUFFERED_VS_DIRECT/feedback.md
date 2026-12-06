### Requirement Group `[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]`
Requirement: The output data, write flag, address, and byte enable are selected from the buffered
request at the read pointer when the buffer is non-empty. When the buffer is empty,
these outputs directly reflect the current input request. For read requests (i_write low),
the byte enable output is set to all ones (16'hffff) when the buffer is empty.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.sv:135: FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_write not low
       Time: 36000 Scope: tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.test_direct_read

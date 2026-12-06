### Requirement Group `[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]`
Requirement: The output data, write flag, address, and byte enable are selected from the buffered
request at the read pointer when the buffer is non-empty. When the buffer is empty,
these outputs directly reflect the current input request. For read requests (i_write low),
the byte enable output is set to all ones (16'hffff) when the buffer is empty.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.sv:203: FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] direct read: o_wdata mismatch. Expected 11112222333344445555666677778888, got deadbeefcafef00d0123456789abcdef
       Time: 57000 Scope: tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.check_outputs

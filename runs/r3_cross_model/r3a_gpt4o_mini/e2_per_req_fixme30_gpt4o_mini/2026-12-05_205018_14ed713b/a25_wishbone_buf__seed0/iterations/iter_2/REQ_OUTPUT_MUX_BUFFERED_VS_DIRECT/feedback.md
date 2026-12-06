### Requirement Group `[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]`
Requirement: The output data, write flag, address, and byte enable are selected from the buffered
request at the read pointer when the buffer is non-empty. When the buffer is empty,
these outputs directly reflect the current input request. For read requests (i_write low),
the byte enable output is set to all ones (16'hffff) when the buffer is empty.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.sv:99: FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write check failed
       Time: 65000 Scope: tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT

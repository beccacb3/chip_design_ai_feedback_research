### Requirement Group `[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]`
Requirement: The output data, write flag, address, and byte enable are selected from the buffered
request at the read pointer when the buffer is non-empty. When the buffer is empty,
these outputs directly reflect the current input request. For read requests (i_write low),
the byte enable output is set to all ones (16'hffff) when the buffer is empty.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running SCENARIO 1: output_direct_write
Running SCENARIO 2: output_direct_read
Running SCENARIO 3: output_from_buffer
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.sv:143: FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer_still_entry0: o_addr expected 0xc0000000, got 0xd0000000
       Time: 605000 Scope: tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.check_outputs

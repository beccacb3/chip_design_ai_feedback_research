### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
[REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
[REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
[REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
[REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
[REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
[REQ_BUFFER_POP_FORWARDING] pop_buffered_request
[REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
[REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
[REQ_ACK_OWED_MANAGEMENT] ack_owed_set
[REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/testbench.sv:388: FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack not high when ack owed cleared
       Time: 1096000 Scope: tb_a25_wishbone_buf.test_ack_owed_clear

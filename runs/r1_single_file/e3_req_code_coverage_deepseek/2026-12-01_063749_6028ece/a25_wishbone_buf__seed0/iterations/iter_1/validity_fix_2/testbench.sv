`timescale 1ns/1ps

module tb_a25_wishbone_buf;

// DUT signals
logic i_clk;
logic i_req;
logic i_write;
logic [127:0] i_wdata;
logic [15:0] i_be;
logic [31:0] i_addr;
logic [127:0] o_rdata;
logic o_ack;
logic o_valid;
logic i_accepted;
logic o_write;
logic [127:0] o_wdata;
logic [15:0] o_be;
logic [31:0] o_addr;
logic [127:0] i_rdata;
logic i_rdata_valid;

// Clock generation
initial i_clk = 0;
always #5 i_clk = ~i_clk;

// DUT instantiation
a25_wishbone_buf dut (
    .i_clk(i_clk),
    .i_req(i_req),
    .i_write(i_write),
    .i_wdata(i_wdata),
    .i_be(i_be),
    .i_addr(i_addr),
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
    .i_accepted(i_accepted),
    .o_write(o_write),
    .o_wdata(o_wdata),
    .o_be(o_be),
    .o_addr(o_addr),
    .i_rdata(i_rdata),
    .i_rdata_valid(i_rdata_valid)
);

// Testbench variables
int test_count = 0;

// Task to initialize inputs
task initialize_inputs();
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 0;
endtask

// Task to wait for clock edge
task wait_clk();
    @(posedge i_clk);
    #1;
endtask

// Task to apply a request
task apply_request(
    input logic req,
    input logic write,
    input logic [127:0] wdata,
    input logic [15:0] be,
    input logic [31:0] addr
);
    i_req = req;
    i_write = write;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
endtask

// Task to check output mux
task check_outputs(
    input logic [127:0] exp_wdata,
    input logic [15:0] exp_be,
    input logic [31:0] exp_addr,
    input logic exp_write,
    input logic exp_valid,
    input string test_name
);
    if (o_wdata !== exp_wdata) $fatal(1, "[%s] FAIL: o_wdata mismatch. Expected %h, got %h", test_name, exp_wdata, o_wdata);
    if (o_be !== exp_be) $fatal(1, "[%s] FAIL: o_be mismatch. Expected %h, got %h", test_name, exp_be, o_be);
    if (o_addr !== exp_addr) $fatal(1, "[%s] FAIL: o_addr mismatch. Expected %h, got %h", test_name, exp_addr, o_addr);
    if (o_write !== exp_write) $fatal(1, "[%s] FAIL: o_write mismatch. Expected %b, got %b", test_name, exp_write, o_write);
    if (o_valid !== exp_valid) $fatal(1, "[%s] FAIL: o_valid mismatch. Expected %b, got %b", test_name, exp_valid, o_valid);
endtask

// Task to check ack
task check_ack(
    input logic exp_ack,
    input string test_name
);
    if (o_ack !== exp_ack) $fatal(1, "[%s] FAIL: o_ack mismatch. Expected %b, got %b", test_name, exp_ack, o_ack);
endtask

// Task to check rdata
task check_rdata(
    input logic [127:0] exp_rdata,
    input string test_name
);
    if (o_rdata !== exp_rdata) $fatal(1, "[%s] FAIL: o_rdata mismatch. Expected %h, got %h", test_name, exp_rdata, o_rdata);
endtask

// Task to check valid signal
task check_valid(
    input logic exp_valid,
    input string test_name
);
    if (o_valid !== exp_valid) $fatal(1, "[%s] FAIL: o_valid mismatch. Expected %b, got %b", test_name, exp_valid, o_valid);
endtask

// Task to drain buffer (accept until empty)
task drain_buffer(input string test_name);
    int max_waits = 10;
    int wait_count = 0;
    // Keep accepting until o_valid goes low or max iterations reached
    while (o_valid && wait_count < max_waits) begin
        i_accepted = 1;
        wait_clk();
        i_accepted = 0;
        wait_count++;
    end
    if (wait_count >= max_waits) $fatal(1, "[%s] FAIL: buffer did not drain", test_name);
endtask

// Test 1: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
task test_write_request_with_buffer_space();
    string test_name = "write_request_with_buffer_space";
    initialize_inputs();
    wait_clk();
    
    // Apply write request with empty buffer
    apply_request(1, 1, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hF0F0, 32'h0000_1000);
    wait_clk();
    
    // Check direct output (buffer empty)
    check_outputs(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hF0F0, 32'h0000_1000, 1'b1, 1'b1, test_name);
    
    // Accept the request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check ack should be high after acceptance
    check_ack(1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    // Check buffer is empty
    apply_request(0, 0, 128'h0, 16'h0, 32'h0);
    wait_clk();
    check_valid(1'b0, test_name);
    
    test_count++;
endtask

// Test 2: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
task test_write_request_buffer_one_slot();
    string test_name = "write_request_buffer_one_slot";
    initialize_inputs();
    wait_clk();
    
    // First write request - will be buffered
    apply_request(1, 1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF, 32'h0000_2000);
    wait_clk();
    
    // Accept first request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Second write request - should be buffered
    apply_request(1, 1, 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788, 16'hFF00, 32'h0000_3000);
    wait_clk();
    
    // Check output shows second request
    check_outputs(128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788, 16'hFF00, 32'h0000_3000, 1'b1, 1'b1, test_name);
    
    // Don't accept, apply third request - should be buffered
    apply_request(1, 1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_4000);
    wait_clk();
    
    // Check output still shows second request (buffer not empty)
    check_outputs(128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788, 16'hFF00, 32'h0000_3000, 1'b1, 1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 3: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
task test_write_request_buffer_full();
    string test_name = "write_request_buffer_full";
    initialize_inputs();
    wait_clk();
    
    // Fill buffer with two requests
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_5000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_6000);
    wait_clk();
    
    // Third request - buffer should be full
    apply_request(1, 1, 128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_7000);
    wait_clk();
    
    // Check output still shows second request
    check_outputs(128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_6000, 1'b1, 1'b1, test_name);
    
    // Accept second request to pop it
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Now third request should be output
    check_outputs(128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_7000, 1'b1, 1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 4: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
task test_buffered_read_request();
    string test_name = "buffered_read_request";
    initialize_inputs();
    wait_clk();
    
    // Write request to fill buffer
    apply_request(1, 1, 128'hDEAD_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_8000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Read request - should be buffered
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_9000);
    wait_clk();
    
    // Check output shows read request
    check_outputs(128'h0, 16'hFFFF, 32'h0000_9000, 1'b0, 1'b1, test_name);
    
    // Accept read request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Provide read data
    i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check read data forwarded
    check_rdata(128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788, test_name);
    check_ack(1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 5: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
task test_buffered_write_request();
    string test_name = "buffered_write_request";
    initialize_inputs();
    wait_clk();
    
    // First write request
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_A000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Second write request - will be buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_B000);
    wait_clk();
    
    // Third write request - buffer now has one entry
    apply_request(1, 1, 128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_C000);
    wait_clk();
    
    // Check output shows second request (buffered)
    check_outputs(128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_B000, 1'b1, 1'b1, test_name);
    
    // Accept second request to pop it
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Now third request should be output
    check_outputs(128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_C000, 1'b1, 1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 6: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
task test_pop_buffered_request();
    string test_name = "pop_buffered_request";
    initialize_inputs();
    wait_clk();
    
    // Fill buffer with one request
    apply_request(1, 1, 128'h1111_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_D000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Second request - buffered
    apply_request(1, 1, 128'h2222_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_E000);
    wait_clk();
    
    // Accept to pop
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Drain buffer
    drain_buffer(test_name);
    
    // Check buffer is empty
    apply_request(0, 0, 128'h0, 16'h0, 32'h0);
    wait_clk();
    check_valid(1'b0, test_name);
    
    test_count++;
endtask

// Test 7: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
task test_pop_with_multiple_buffered();
    string test_name = "pop_with_multiple_buffered";
    initialize_inputs();
    wait_clk();
    
    // Fill buffer with two requests
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_F000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_F100);
    wait_clk();
    
    apply_request(1, 1, 128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_F200);
    wait_clk();
    
    // Check output shows first buffered request
    check_outputs(128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_F100, 1'b1, 1'b1, test_name);
    
    // Pop first buffered
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check output shows second buffered request
    check_outputs(128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_F200, 1'b1, 1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 8: [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
task test_simultaneous_push_pop();
    string test_name = "simultaneous_push_pop";
    initialize_inputs();
    wait_clk();
    
    // Fill buffer with one request
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_1000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Second request - buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_2000);
    wait_clk();
    
    // Simultaneous push and pop: accept current and apply new
    i_accepted = 1;
    apply_request(1, 1, 128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_3000);
    wait_clk();
    i_accepted = 0;
    
    // Check output shows new request (pushed)
    check_outputs(128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_3000, 1'b1, 1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 9: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
task test_ack_owed_set();
    string test_name = "ack_owed_set";
    initialize_inputs();
    wait_clk();
    
    // Write request - direct ack
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_4000);
    wait_clk();
    
    // Accept first request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Don't accept, apply another write - should be buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_5000);
    wait_clk();
    
    // Check ack should be low (owed)
    check_ack(1'b0, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 10: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
task test_ack_owed_clear();
    string test_name = "ack_owed_clear";
    initialize_inputs();
    wait_clk();
    
    // Write request - direct ack
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_6000);
    wait_clk();
    
    // Accept first request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Don't accept, apply another write - should be buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_7000);
    wait_clk();
    
    // Accept first request to clear owed ack
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check ack should be high now
    check_ack(1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 11: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer
task test_output_from_buffer();
    string test_name = "output_from_buffer";
    initialize_inputs();
    wait_clk();
    
    // Fill buffer with one request
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_8000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Second request - buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_9000);
    wait_clk();
    
    // Apply different request - output should still show buffered
    apply_request(1, 1, 128'hCCCC_0000_0000_0000_0000_0000_0000_0000, 16'h0004, 32'h0000_A000);
    wait_clk();
    
    // Check output shows buffered request
    check_outputs(128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_9000, 1'b1, 1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 12: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
task test_output_direct_write();
    string test_name = "output_direct_write";
    initialize_inputs();
    wait_clk();
    
    // Direct write request
    apply_request(1, 1, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hF0F0, 32'h0000_B000);
    wait_clk();
    
    // Check direct output
    check_outputs(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hF0F0, 32'h0000_B000, 1'b1, 1'b1, test_name);
    
    // Accept and drain
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 13: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
task test_output_direct_read();
    string test_name = "output_direct_read";
    initialize_inputs();
    wait_clk();
    
    // Direct read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_C000);
    wait_clk();
    
    // Check direct output with be = all ones
    check_outputs(128'h0, 16'hFFFF, 32'h0000_C000, 1'b0, 1'b1, test_name);
    
    // Accept and provide read data
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    test_count++;
endtask

// Test 14: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
task test_ack_direct_write();
    string test_name = "ack_direct_write";
    initialize_inputs();
    wait_clk();
    
    // Direct write request
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_D000);
    wait_clk();
    
    // Accept the request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check ack
    check_ack(1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 15: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
task test_ack_read_data_valid();
    string test_name = "ack_read_data_valid";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_E000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Provide read data
    i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check ack
    check_ack(1'b1, test_name);
    
    test_count++;
endtask

// Test 16: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
task test_ack_owed_pop();
    string test_name = "ack_owed_pop";
    initialize_inputs();
    wait_clk();
    
    // Write request - direct ack
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_F000);
    wait_clk();
    
    // Accept first request
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Don't accept, apply another write - should be buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_F100);
    wait_clk();
    
    // Accept first request to pop and clear owed ack
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check ack should be high
    check_ack(1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 17: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
task test_valid_with_buffered();
    string test_name = "valid_with_buffered";
    initialize_inputs();
    wait_clk();
    
    // Fill buffer with one request
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_1000);
    wait_clk();
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Second request - buffered
    apply_request(1, 1, 128'hBBBB_0000_0000_0000_0000_0000_0000_0000, 16'h0002, 32'h0000_2000);
    wait_clk();
    
    // Remove request input - valid should still be high due to buffer
    apply_request(0, 0, 128'h0, 16'h0, 32'h0);
    wait_clk();
    
    check_valid(1'b1, test_name);
    
    // Drain buffer
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 18: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
task test_valid_with_new_request();
    string test_name = "valid_with_new_request";
    initialize_inputs();
    wait_clk();
    
    // New request
    apply_request(1, 1, 128'hAAAA_0000_0000_0000_0000_0000_0000_0000, 16'h0001, 32'h0000_3000);
    wait_clk();
    
    check_valid(1'b1, test_name);
    
    // Accept and drain
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    drain_buffer(test_name);
    
    test_count++;
endtask

// Test 19: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
task test_valid_suppressed_waiting_rdata();
    string test_name = "valid_suppressed_waiting_rdata";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_4000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check valid should be low while waiting for read data
    check_valid(1'b0, test_name);
    
    // Provide read data
    i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check valid should be high again
    check_valid(1'b1, test_name);
    
    test_count++;
endtask

// Test 20: [REQ_READ_DATA_FORWARDING] valid_zero_read_data
task test_valid_zero_read_data();
    string test_name = "valid_zero_read_data";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_5000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Provide zero read data
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check read data forwarded
    check_rdata(128'h0, test_name);
    
    test_count++;
endtask

// Test 21: [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
task test_valid_nonzero_read_data();
    string test_name = "valid_nonzero_read_data";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_6000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Provide nonzero read data
    i_rdata = 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check read data forwarded
    check_rdata(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, test_name);
    
    test_count++;
endtask

// Test 22: [REQ_BUSY_READING_STATE] busy_reading_set
task test_busy_reading_set();
    string test_name = "busy_reading_set";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_7000);
    wait_clk();
    
    // Check valid is high and write is low (read in progress)
    check_valid(1'b1, test_name);
    if (o_write !== 1'b0) $fatal(1, "[%s] FAIL: o_write should be low for read", test_name);
    
    // Accept and complete read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    test_count++;
endtask

// Test 23: [REQ_BUSY_READING_STATE] busy_reading_clear
task test_busy_reading_clear();
    string test_name = "busy_reading_clear";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_8000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Provide read data
    i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check read data forwarded and ack high
    check_rdata(128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788, test_name);
    check_ack(1'b1, test_name);
    
    test_count++;
endtask

// Test 24: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
task test_wait_rdata_set();
    string test_name = "wait_rdata_set";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_9000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Check valid should be low (waiting for read data)
    check_valid(1'b0, test_name);
    
    // Complete read
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    test_count++;
endtask

// Test 25: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
task test_wait_rdata_clear();
    string test_name = "wait_rdata_clear";
    initialize_inputs();
    wait_clk();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h0000_A000);
    wait_clk();
    
    // Accept read
    i_accepted = 1;
    wait_clk();
    i_accepted = 0;
    
    // Provide read data
    i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
    i_rdata_valid = 1;
    wait_clk();
    i_rdata_valid = 0;
    
    // Check valid should be high again
    check_valid(1'b1, test_name);
    
    test_count++;
endtask

// Main test sequence
initial begin
    initialize_inputs();
    wait_clk();
    
    // Run all tests
    test_write_request_with_buffer_space();
    test_write_request_buffer_one_slot();
    test_write_request_buffer_full();
    test_buffered_read_request();
    test_buffered_write_request();
    test_pop_buffered_request();
    test_pop_with_multiple_buffered();
    test_simultaneous_push_pop();
    test_ack_owed_set();
    test_ack_owed_clear();
    test_output_from_buffer();
    test_output_direct_write();
    test_output_direct_read();
    test_ack_direct_write();
    test_ack_read_data_valid();
    test_ack_owed_pop();
    test_valid_with_buffered();
    test_valid_with_new_request();
    test_valid_suppressed_waiting_rdata();
    test_valid_zero_read_data();
    test_valid_nonzero_read_data();
    test_busy_reading_set();
    test_busy_reading_clear();
    test_wait_rdata_set();
    test_wait_rdata_clear();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

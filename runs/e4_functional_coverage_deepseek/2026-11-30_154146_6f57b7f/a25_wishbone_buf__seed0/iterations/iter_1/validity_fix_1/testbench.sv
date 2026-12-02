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
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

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

// Testbench local variables
logic [127:0] expected_wdata;
logic [15:0] expected_be;
logic [31:0] expected_addr;
logic expected_write;
logic [127:0] expected_rdata;
logic expected_ack;
logic expected_valid;

// Helper task to initialize inputs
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

// Task to apply a clock edge
task apply_clock();
    @(posedge i_clk);
    #1; // Small delay to avoid races
endtask

// Task to check outputs against expected values
task check_outputs(string test_name, string req_id);
    if (o_ack !== expected_ack) begin
        $fatal(1, "[%s] %s: o_ack mismatch. Expected %0b, got %0b", req_id, test_name, expected_ack, o_ack);
    end
    if (o_valid !== expected_valid) begin
        $fatal(1, "[%s] %s: o_valid mismatch. Expected %0b, got %0b", req_id, test_name, expected_valid, o_valid);
    end
    if (o_write !== expected_write) begin
        $fatal(1, "[%s] %s: o_write mismatch. Expected %0b, got %0b", req_id, test_name, expected_write, o_write);
    end
    if (o_wdata !== expected_wdata) begin
        $fatal(1, "[%s] %s: o_wdata mismatch. Expected %h, got %h", req_id, test_name, expected_wdata, o_wdata);
    end
    if (o_be !== expected_be) begin
        $fatal(1, "[%s] %s: o_be mismatch. Expected %h, got %h", req_id, test_name, expected_be, o_be);
    end
    if (o_addr !== expected_addr) begin
        $fatal(1, "[%s] %s: o_addr mismatch. Expected %h, got %h", req_id, test_name, expected_addr, o_addr);
    end
    if (o_rdata !== expected_rdata) begin
        $fatal(1, "[%s] %s: o_rdata mismatch. Expected %h, got %h", req_id, test_name, expected_rdata, o_rdata);
    end
endtask

// Test 1: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
task test_write_request_with_buffer_space();
    string test_name = "write_request_with_buffer_space";
    initialize_inputs();
    apply_clock();
    
    // Initial state: buffer empty, no requests, i_write=0 so o_be=FFFF
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;
    expected_addr = 32'h0;
    expected_rdata = 128'h0;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Apply write request with acceptance
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h1000;
    i_accepted = 1;
    apply_clock();
    
    // After clock: write should be buffered, ack should be high (direct accept)
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hDEADBEEF;
    expected_be = 16'hFFFF;
    expected_addr = 32'h1000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // After clearing request, buffer should still have the write, ack should be 0
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hDEADBEEF;
    expected_be = 16'hFFFF;
    expected_addr = 32'h1000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
endtask

// Test 2: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
task test_write_request_buffer_one_slot();
    string test_name = "write_request_buffer_one_slot";
    initialize_inputs();
    apply_clock();
    
    // First write request with acceptance
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA;
    i_be = 16'h00FF;
    i_addr = 32'h2000;
    i_accepted = 1;
    apply_clock();
    
    // First write buffered, ack high
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hAAAA;
    expected_be = 16'h00FF;
    expected_addr = 32'h2000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Second write request while buffer has one entry
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBBBB;
    i_be = 16'hF0F0;
    i_addr = 32'h3000;
    i_accepted = 1;
    apply_clock();
    
    // Second write should be buffered, ack high
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hAAAA; // Still showing first buffered request
    expected_be = 16'h00FF;
    expected_addr = 32'h2000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Both writes buffered, still showing first
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hAAAA;
    expected_be = 16'h00FF;
    expected_addr = 32'h2000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
endtask

// Test 3: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
task test_write_request_buffer_full();
    string test_name = "write_request_buffer_full";
    initialize_inputs();
    apply_clock();
    
    // Fill buffer with two writes
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1111;
    i_be = 16'h0001;
    i_addr = 32'h4000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h2222;
    i_be = 16'h0010;
    i_addr = 32'h5000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Buffer full, try third write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h3333;
    i_be = 16'h0100;
    i_addr = 32'h6000;
    i_accepted = 1;
    apply_clock();
    
    // Third write should NOT be buffered, ack should be 0
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1111;
    expected_be = 16'h0001;
    expected_addr = 32'h4000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Still full, showing first entry
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1111;
    expected_be = 16'h0001;
    expected_addr = 32'h4000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
endtask

// Test 4: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
task test_buffered_read_request();
    string test_name = "buffered_read_request";
    initialize_inputs();
    apply_clock();
    
    // Read request when buffer empty
    i_req = 1;
    i_write = 0;
    i_addr = 32'h7000;
    i_accepted = 1;
    apply_clock();
    
    // Read should be forwarded directly, not buffered
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // All ones for read
    expected_addr = 32'h7000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Now buffer a write first
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hABCD;
    i_be = 16'h00FF;
    i_addr = 32'h8000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Now try read request while buffer has write
    i_req = 1;
    i_write = 0;
    i_addr = 32'h9000;
    i_accepted = 1;
    apply_clock();
    
    // Read should be buffered (since buffer not full)
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1; // Still showing buffered write
    expected_wdata = 128'hABCD;
    expected_be = 16'h00FF;
    expected_addr = 32'h8000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Both buffered, showing first (write)
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hABCD;
    expected_be = 16'h00FF;
    expected_addr = 32'h8000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
endtask

// Test 5: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
task test_buffered_write_request();
    string test_name = "buffered_write_request";
    initialize_inputs();
    apply_clock();
    
    // Write request with acceptance
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234;
    i_be = 16'h0F0F;
    i_addr = 32'hA000;
    i_accepted = 1;
    apply_clock();
    
    // Write buffered, ack high
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234;
    expected_be = 16'h0F0F;
    expected_addr = 32'hA000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Write still buffered
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234;
    expected_be = 16'h0F0F;
    expected_addr = 32'hA000;
    check_outputs(test_name, "REQ_WRITE_REQUEST_BUFFERING");
endtask

// Test 6: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
task test_pop_buffered_request();
    string test_name = "pop_buffered_request";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h5555;
    i_be = 16'hFFFF;
    i_addr = 32'hB000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Now accept the buffered request
    i_accepted = 1;
    apply_clock();
    
    // After pop, buffer should be empty
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_BUFFER_POP_FORWARDING");
    
    // Clear accepted
    i_accepted = 0;
    apply_clock();
endtask

// Test 7: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
task test_pop_with_multiple_buffered();
    string test_name = "pop_with_multiple_buffered";
    initialize_inputs();
    apply_clock();
    
    // Buffer two writes
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1111;
    i_be = 16'h0001;
    i_addr = 32'hC000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h2222;
    i_be = 16'h0010;
    i_addr = 32'hD000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Accept first buffered request
    i_accepted = 1;
    apply_clock();
    
    // After pop, should show second buffered request
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h2222;
    expected_be = 16'h0010;
    expected_addr = 32'hD000;
    check_outputs(test_name, "REQ_BUFFER_POP_FORWARDING");
    
    // Accept second buffered request
    apply_clock();
    
    // After second pop, buffer empty
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_BUFFER_POP_FORWARDING");
    
    i_accepted = 0;
    apply_clock();
endtask

// Test 8: [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
task test_simultaneous_push_pop();
    string test_name = "simultaneous_push_pop";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA;
    i_be = 16'h00FF;
    i_addr = 32'hE000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Now push new write and pop existing simultaneously
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBBBB;
    i_be = 16'hF0F0;
    i_addr = 32'hF000;
    i_accepted = 1;
    apply_clock();
    
    // After simultaneous push/pop, buffer should have one entry (the new one)
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hBBBB;
    expected_be = 16'hF0F0;
    expected_addr = 32'hF000;
    check_outputs(test_name, "REQ_SIMULTANEOUS_PUSH_POP");
    
    // Clear signals
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Buffer should still have the new write
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hBBBB;
    expected_be = 16'hF0F0;
    expected_addr = 32'hF000;
    check_outputs(test_name, "REQ_SIMULTANEOUS_PUSH_POP");
endtask

// Test 9: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
task test_ack_owed_set();
    string test_name = "ack_owed_set";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234;
    i_be = 16'h00FF;
    i_addr = 32'h1000;
    i_accepted = 1;
    apply_clock();
    
    // Write buffered, ack high
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234;
    expected_be = 16'h00FF;
    expected_addr = 32'h1000;
    check_outputs(test_name, "REQ_ACK_OWED_MANAGEMENT");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Now ack should be 0, but ack_owed should be set internally
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234;
    expected_be = 16'h00FF;
    expected_addr = 32'h1000;
    check_outputs(test_name, "REQ_ACK_OWED_MANAGEMENT");
endtask

// Test 10: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
task test_ack_owed_clear();
    string test_name = "ack_owed_clear";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h5678;
    i_be = 16'h0F0F;
    i_addr = 32'h2000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Accept the buffered write to clear ack_owed
    i_accepted = 1;
    apply_clock();
    
    // After pop, ack_owed should be cleared
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_ACK_OWED_MANAGEMENT");
    
    i_accepted = 0;
    apply_clock();
endtask

// Test 11: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer
task test_output_from_buffer();
    string test_name = "output_from_buffer";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEAD;
    i_be = 16'h00FF;
    i_addr = 32'h3000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Outputs should reflect buffered request
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hDEAD;
    expected_be = 16'h00FF;
    expected_addr = 32'h3000;
    check_outputs(test_name, "REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT");
endtask

// Test 12: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
task test_output_direct_write();
    string test_name = "output_direct_write";
    initialize_inputs();
    apply_clock();
    
    // Direct write request (buffer empty)
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h4000;
    i_accepted = 1;
    apply_clock();
    
    // Outputs should directly reflect inputs
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hBEEF;
    expected_be = 16'hFFFF;
    expected_addr = 32'h4000;
    check_outputs(test_name, "REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT");
endtask

// Test 13: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
task test_output_direct_read();
    string test_name = "output_direct_read";
    initialize_inputs();
    apply_clock();
    
    // Direct read request (buffer empty)
    i_req = 1;
    i_write = 0;
    i_addr = 32'h5000;
    i_accepted = 1;
    apply_clock();
    
    // Outputs should reflect read request, be = all ones
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;
    expected_addr = 32'h5000;
    check_outputs(test_name, "REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT");
endtask

// Test 14: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
task test_ack_direct_write();
    string test_name = "ack_direct_write";
    initialize_inputs();
    apply_clock();
    
    // Direct write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCAFE;
    i_be = 16'h00FF;
    i_addr = 32'h6000;
    i_accepted = 1;
    apply_clock();
    
    // Ack should be high for direct write
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hCAFE;
    expected_be = 16'h00FF;
    expected_addr = 32'h6000;
    check_outputs(test_name, "REQ_ACKNOWLEDGMENT_GENERATION");
endtask

// Test 15: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
task test_ack_read_data_valid();
    string test_name = "ack_read_data_valid";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h7000;
    i_accepted = 1;
    apply_clock();
    
    // Read forwarded, no ack yet
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;
    expected_addr = 32'h7000;
    check_outputs(test_name, "REQ_ACKNOWLEDGMENT_GENERATION");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Provide read data
    i_rdata = 128'h12345678;
    i_rdata_valid = 1;
    apply_clock();
    
    // Ack should be high, rdata forwarded
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    expected_rdata = 128'h12345678;
    check_outputs(test_name, "REQ_ACKNOWLEDGMENT_GENERATION");
    
    // Clear read data
    i_rdata = 128'h0;
    i_rdata_valid = 0;
    apply_clock();
endtask

// Test 16: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
task test_ack_owed_pop();
    string test_name = "ack_owed_pop";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hABCD;
    i_be = 16'h00FF;
    i_addr = 32'h8000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Accept the buffered write
    i_accepted = 1;
    apply_clock();
    
    // After pop, ack should be high (ack_owed satisfied)
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_ACKNOWLEDGMENT_GENERATION");
    
    i_accepted = 0;
    apply_clock();
endtask

// Test 17: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
task test_valid_with_buffered();
    string test_name = "valid_with_buffered";
    initialize_inputs();
    apply_clock();
    
    // Buffer a write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1111;
    i_be = 16'h00FF;
    i_addr = 32'h9000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Valid should be high with buffered request
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1111;
    expected_be = 16'h00FF;
    expected_addr = 32'h9000;
    check_outputs(test_name, "REQ_VALID_OUTPUT_CONTROL");
endtask

// Test 18: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
task test_valid_with_new_request();
    string test_name = "valid_with_new_request";
    initialize_inputs();
    apply_clock();
    
    // New write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h2222;
    i_be = 16'h0F0F;
    i_addr = 32'hA000;
    i_accepted = 1;
    apply_clock();
    
    // Valid should be high with new request
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h2222;
    expected_be = 16'h0F0F;
    expected_addr = 32'hA000;
    check_outputs(test_name, "REQ_VALID_OUTPUT_CONTROL");
endtask

// Test 19: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
task test_valid_suppressed_waiting_rdata();
    string test_name = "valid_suppressed_waiting_rdata";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'hB000;
    i_accepted = 1;
    apply_clock();
    
    // Valid should be high initially
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;
    expected_addr = 32'hB000;
    check_outputs(test_name, "REQ_VALID_OUTPUT_CONTROL");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Now waiting for rdata, valid should be low
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_VALID_OUTPUT_CONTROL");
    
    // Provide rdata
    i_rdata = 128'hDEADBEEF;
    i_rdata_valid = 1;
    apply_clock();
    
    // After rdata, valid should be low (no new request)
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    expected_rdata = 128'hDEADBEEF;
    check_outputs(test_name, "REQ_VALID_OUTPUT_CONTROL");
    
    i_rdata = 128'h0;
    i_rdata_valid = 0;
    apply_clock();
endtask

// Test 20: [REQ_READ_DATA_FORWARDING] valid_zero_read_data
task test_valid_zero_read_data();
    string test_name = "valid_zero_read_data";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'hC000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Provide zero read data
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    apply_clock();
    
    // Zero data should be forwarded
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    expected_rdata = 128'h0;
    check_outputs(test_name, "REQ_READ_DATA_FORWARDING");
    
    i_rdata_valid = 0;
    apply_clock();
endtask

// Test 21: [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
task test_valid_nonzero_read_data();
    string test_name = "valid_nonzero_read_data";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'hD000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Provide nonzero read data
    i_rdata = 128'h123456789ABCDEF0;
    i_rdata_valid = 1;
    apply_clock();
    
    // Nonzero data should be forwarded
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    expected_rdata = 128'h123456789ABCDEF0;
    check_outputs(test_name, "REQ_READ_DATA_FORWARDING");
    
    i_rdata_valid = 0;
    apply_clock();
endtask

// Test 22: [REQ_BUSY_READING_STATE] busy_reading_set
task test_busy_reading_set();
    string test_name = "busy_reading_set";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'hE000;
    i_accepted = 1;
    apply_clock();
    
    // Busy reading should be set (valid high, write low)
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;
    expected_addr = 32'hE000;
    check_outputs(test_name, "REQ_BUSY_READING_STATE");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Still busy reading, valid low
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_BUSY_READING_STATE");
endtask

// Test 23: [REQ_BUSY_READING_STATE] busy_reading_clear
task test_busy_reading_clear();
    string test_name = "busy_reading_clear";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'hF000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Provide rdata to clear busy reading
    i_rdata = 128'hABCD;
    i_rdata_valid = 1;
    apply_clock();
    
    // Busy reading should be cleared
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    expected_rdata = 128'hABCD;
    check_outputs(test_name, "REQ_BUSY_READING_STATE");
    
    i_rdata_valid = 0;
    apply_clock();
endtask

// Test 24: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
task test_wait_rdata_set();
    string test_name = "wait_rdata_set";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h10000;
    i_accepted = 1;
    apply_clock();
    
    // Wait rdata should be set
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;
    expected_addr = 32'h10000;
    check_outputs(test_name, "REQ_WAIT_RDATA_VALID_STATE");
    
    // Clear request and acceptance
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Still waiting for rdata
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    check_outputs(test_name, "REQ_WAIT_RDATA_VALID_STATE");
endtask

// Test 25: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
task test_wait_rdata_clear();
    string test_name = "wait_rdata_clear";
    initialize_inputs();
    apply_clock();
    
    // Read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h11000;
    i_accepted = 1;
    apply_clock();
    
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    i_accepted = 0;
    apply_clock();
    
    // Provide rdata to clear wait state
    i_rdata = 128'h1234;
    i_rdata_valid = 1;
    apply_clock();
    
    // Wait rdata should be cleared
    expected_ack = 1;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF; // Empty buffer with i_write=0
    expected_addr = 32'h0;
    expected_rdata = 128'h1234;
    check_outputs(test_name, "REQ_WAIT_RDATA_VALID_STATE");
    
    i_rdata_valid = 0;
    apply_clock();
endtask

// Main test sequence
initial begin
    // Initialize
    initialize_inputs();
    apply_clock();
    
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
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

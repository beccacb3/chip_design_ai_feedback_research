`timescale 1ns/1ps

module tb_a25_wishbone_buf;

// DUT interface signals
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

// Task to apply reset (initialize all inputs)
task reset_dut();
    begin
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        @(posedge i_clk);
        #1;
    end
endtask

// Task to apply a request and wait for DUT to settle
task apply_request(
    input logic req,
    input logic write,
    input logic [127:0] wdata,
    input logic [15:0] be,
    input logic [31:0] addr
);
    begin
        i_req = req;
        i_write = write;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        @(posedge i_clk);
        #1;
    end
endtask

// Task to apply bus acceptance and wait for DUT to settle
task apply_acceptance(input logic accepted);
    begin
        i_accepted = accepted;
        @(posedge i_clk);
        #1;
        @(posedge i_clk);
        #1;
    end
endtask

// Task to apply read data and wait for DUT to settle
task apply_read_data(input logic [127:0] rdata, input logic valid);
    begin
        i_rdata = rdata;
        i_rdata_valid = valid;
        @(posedge i_clk);
        #1;
        @(posedge i_clk);
        #1;
    end
endtask

// Task to check outputs
task check_outputs(
    input logic [127:0] exp_wdata,
    input logic [15:0] exp_be,
    input logic [31:0] exp_addr,
    input logic exp_write,
    input logic exp_ack,
    input logic exp_valid,
    input string test_name
);
    begin
        if (o_wdata !== exp_wdata) begin
            $fatal(1, "[%s] FAIL: o_wdata mismatch. Expected %h, got %h", test_name, exp_wdata, o_wdata);
        end
        if (o_be !== exp_be) begin
            $fatal(1, "[%s] FAIL: o_be mismatch. Expected %h, got %h", test_name, exp_be, o_be);
        end
        if (o_addr !== exp_addr) begin
            $fatal(1, "[%s] FAIL: o_addr mismatch. Expected %h, got %h", test_name, exp_addr, o_addr);
        end
        if (o_write !== exp_write) begin
            $fatal(1, "[%s] FAIL: o_write mismatch. Expected %b, got %b", test_name, exp_write, o_write);
        end
        if (o_ack !== exp_ack) begin
            $fatal(1, "[%s] FAIL: o_ack mismatch. Expected %b, got %b", test_name, exp_ack, o_ack);
        end
        if (o_valid !== exp_valid) begin
            $fatal(1, "[%s] FAIL: o_valid mismatch. Expected %b, got %b", test_name, exp_valid, o_valid);
        end
    end
endtask

// Task to check read data output
task check_rdata(input logic [127:0] exp_rdata, input string test_name);
    begin
        if (o_rdata !== exp_rdata) begin
            $fatal(1, "[%s] FAIL: o_rdata mismatch. Expected %h, got %h", test_name, exp_rdata, o_rdata);
        end
    end
endtask

// Test 1: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
initial begin
    reset_dut();
    
    // Apply write request with buffer empty
    apply_request(1, 1, 128'hDEAD_BEEF, 16'hFFFF, 32'h1000);
    
    // Check direct output (buffer empty, so direct)
    check_outputs(128'hDEAD_BEEF, 16'hFFFF, 32'h1000, 1, 1, 1, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Accept the request
    apply_acceptance(1);
    
    // Check ack cleared
    check_outputs(128'hDEAD_BEEF, 16'hFFFF, 32'h1000, 1, 0, 0, "REQ_WRITE_REQUEST_BUFFERING");
    
    $display("PASS: write_request_with_buffer_space");
end

// Test 2: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
initial begin
    #20; // Wait for previous test to complete
    reset_dut();
    
    // First write request - direct
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h2000);
    apply_acceptance(1);
    
    // Second write request - should be buffered
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h3000);
    
    // Check output is still first request (buffer empty, direct)
    check_outputs(128'hAAAA, 16'h00FF, 32'h2000, 1, 0, 0, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Accept first request, pop buffer
    apply_acceptance(1);
    
    // Now output should be buffered second request with ack asserted (owed ack satisfied)
    check_outputs(128'hBBBB, 16'hFF00, 32'h3000, 1, 1, 1, "REQ_WRITE_REQUEST_BUFFERING");
    
    $display("PASS: write_request_buffer_one_slot");
end

// Test 3: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
initial begin
    #40; // Wait for previous tests
    reset_dut();
    
    // Fill buffer with two writes
    apply_request(1, 1, 128'h1111, 16'h0001, 32'h4000);
    apply_acceptance(1);
    apply_request(1, 1, 128'h2222, 16'h0002, 32'h5000);
    apply_acceptance(1);
    apply_request(1, 1, 128'h3333, 16'h0003, 32'h6000);
    apply_acceptance(1);
    
    // Buffer should be full now (2 entries)
    // Third request should not be buffered
    apply_request(1, 1, 128'h4444, 16'h0004, 32'h7000);
    
    // Check output is first buffered request
    check_outputs(128'h1111, 16'h0001, 32'h4000, 1, 0, 1, "REQ_WRITE_REQUEST_BUFFERING");
    
    $display("PASS: write_request_buffer_full");
end

// Test 4: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
initial begin
    #60; // Wait for previous tests
    reset_dut();
    
    // Write request to fill buffer
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h8000);
    apply_acceptance(1);
    
    // Read request - should be buffered
    apply_request(1, 0, 128'h0, 16'h0, 32'h9000);
    
    // Check output is write request (buffer empty, direct)
    check_outputs(128'hAAAA, 16'h00FF, 32'h8000, 1, 0, 0, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Accept write, pop buffer
    apply_acceptance(1);
    
    // Now output should be read request
    check_outputs(128'h0, 16'hFFFF, 32'h9000, 0, 1, 1, "REQ_WRITE_REQUEST_BUFFERING");
    
    $display("PASS: buffered_read_request");
end

// Test 5: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
initial begin
    #80; // Wait for previous tests
    reset_dut();
    
    // Write request to fill buffer
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'hA000);
    apply_acceptance(1);
    
    // Another write request - should be buffered
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'hB000);
    
    // Check output is first write (buffer empty, direct)
    check_outputs(128'hAAAA, 16'h00FF, 32'hA000, 1, 0, 0, "REQ_WRITE_REQUEST_BUFFERING");
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Now output should be buffered write
    check_outputs(128'hBBBB, 16'hFF00, 32'hB000, 1, 1, 1, "REQ_WRITE_REQUEST_BUFFERING");
    
    $display("PASS: buffered_write_request");
end

// Test 6: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
initial begin
    #100; // Wait for previous tests
    reset_dut();
    
    // Fill buffer with one write
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'hC000);
    apply_acceptance(1);
    
    // Add second write to buffer
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'hD000);
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Check output is second write
    check_outputs(128'hBBBB, 16'hFF00, 32'hD000, 1, 1, 1, "REQ_BUFFER_POP_FORWARDING");
    
    $display("PASS: pop_buffered_request");
end

// Test 7: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
initial begin
    #120; // Wait for previous tests
    reset_dut();
    
    // Fill buffer with two writes
    apply_request(1, 1, 128'h1111, 16'h0001, 32'hE000);
    apply_acceptance(1);
    apply_request(1, 1, 128'h2222, 16'h0002, 32'hF000);
    apply_acceptance(1);
    
    // Add third write to buffer
    apply_request(1, 1, 128'h3333, 16'h0003, 32'h10000);
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Check output is second write
    check_outputs(128'h2222, 16'h0002, 32'hF000, 1, 1, 1, "REQ_BUFFER_POP_FORWARDING");
    
    // Accept second write, pop buffer
    apply_acceptance(1);
    
    // Check output is third write
    check_outputs(128'h3333, 16'h0003, 32'h10000, 1, 1, 1, "REQ_BUFFER_POP_FORWARDING");
    
    $display("PASS: pop_with_multiple_buffered");
end

// Test 8: [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
initial begin
    #140; // Wait for previous tests
    reset_dut();
    
    // Fill buffer with one write
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h11000);
    apply_acceptance(1);
    
    // Add second write to buffer
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h12000);
    
    // Accept first write and add third write simultaneously
    i_accepted = 1;
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCCCC;
    i_be = 16'h0F0F;
    i_addr = 32'h13000;
    @(posedge i_clk);
    #1;
    @(posedge i_clk);
    #1;
    
    // Check output is second write (buffer should have 2 entries)
    check_outputs(128'hBBBB, 16'hFF00, 32'h12000, 1, 1, 1, "REQ_SIMULTANEOUS_PUSH_POP");
    
    $display("PASS: simultaneous_push_pop");
end

// Test 9: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
initial begin
    #160; // Wait for previous tests
    reset_dut();
    
    // Write request - direct
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h14000);
    apply_acceptance(1);
    
    // Second write - should be buffered, ack owed
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h15000);
    
    // Check ack is not asserted (owed)
    check_outputs(128'hAAAA, 16'h00FF, 32'h14000, 1, 0, 0, "REQ_ACK_OWED_MANAGEMENT");
    
    $display("PASS: ack_owed_set");
end

// Test 10: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
initial begin
    #180; // Wait for previous tests
    reset_dut();
    
    // Write request - direct
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h16000);
    apply_acceptance(1);
    
    // Second write - should be buffered, ack owed
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h17000);
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Check ack is asserted (owed cleared)
    check_outputs(128'hBBBB, 16'hFF00, 32'h17000, 1, 1, 1, "REQ_ACK_OWED_MANAGEMENT");
    
    $display("PASS: ack_owed_clear");
end

// Test 11: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer
initial begin
    #200; // Wait for previous tests
    reset_dut();
    
    // Fill buffer with one write
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h18000);
    apply_acceptance(1);
    
    // Add second write to buffer
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h19000);
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Check output is from buffer
    check_outputs(128'hBBBB, 16'hFF00, 32'h19000, 1, 1, 1, "REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT");
    
    $display("PASS: output_from_buffer");
end

// Test 12: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
initial begin
    #220; // Wait for previous tests
    reset_dut();
    
    // Write request - direct
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h1A000);
    
    // Check output is direct
    check_outputs(128'hAAAA, 16'h00FF, 32'h1A000, 1, 1, 1, "REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT");
    
    $display("PASS: output_direct_write");
end

// Test 13: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
initial begin
    #240; // Wait for previous tests
    reset_dut();
    
    // Read request - direct
    apply_request(1, 0, 128'h0, 16'h0, 32'h1B000);
    
    // Check output is direct with be = all ones
    check_outputs(128'h0, 16'hFFFF, 32'h1B000, 0, 1, 1, "REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT");
    
    $display("PASS: output_direct_read");
end

// Test 14: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
initial begin
    #260; // Wait for previous tests
    reset_dut();
    
    // Write request - direct
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h1C000);
    
    // Check ack is asserted
    check_outputs(128'hAAAA, 16'h00FF, 32'h1C000, 1, 1, 1, "REQ_ACKNOWLEDGMENT_GENERATION");
    
    $display("PASS: ack_direct_write");
end

// Test 15: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
initial begin
    #280; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h1D000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Provide read data
    apply_read_data(128'hDEAD_BEEF, 1);
    
    // Check ack is asserted
    check_outputs(128'h0, 16'hFFFF, 32'h1D000, 0, 1, 0, "REQ_ACKNOWLEDGMENT_GENERATION");
    
    $display("PASS: ack_read_data_valid");
end

// Test 16: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
initial begin
    #300; // Wait for previous tests
    reset_dut();
    
    // Write request - direct
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h1E000);
    apply_acceptance(1);
    
    // Second write - buffered, ack owed
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h1F000);
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Check ack is asserted
    check_outputs(128'hBBBB, 16'hFF00, 32'h1F000, 1, 1, 1, "REQ_ACKNOWLEDGMENT_GENERATION");
    
    $display("PASS: ack_owed_pop");
end

// Test 17: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
initial begin
    #320; // Wait for previous tests
    reset_dut();
    
    // Fill buffer with one write
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h20000);
    apply_acceptance(1);
    
    // Add second write to buffer
    apply_request(1, 1, 128'hBBBB, 16'hFF00, 32'h21000);
    
    // Accept first write, pop buffer
    apply_acceptance(1);
    
    // Check valid is asserted
    check_outputs(128'hBBBB, 16'hFF00, 32'h21000, 1, 1, 1, "REQ_VALID_OUTPUT_CONTROL");
    
    $display("PASS: valid_with_buffered");
end

// Test 18: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
initial begin
    #340; // Wait for previous tests
    reset_dut();
    
    // New write request
    apply_request(1, 1, 128'hAAAA, 16'h00FF, 32'h22000);
    
    // Check valid is asserted
    check_outputs(128'hAAAA, 16'h00FF, 32'h22000, 1, 1, 1, "REQ_VALID_OUTPUT_CONTROL");
    
    $display("PASS: valid_with_new_request");
end

// Test 19: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
initial begin
    #360; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h23000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Check valid is suppressed while waiting for rdata
    check_outputs(128'h0, 16'hFFFF, 32'h23000, 0, 0, 0, "REQ_VALID_OUTPUT_CONTROL");
    
    $display("PASS: valid_suppressed_waiting_rdata");
end

// Test 20: [REQ_READ_DATA_FORWARDING] valid_zero_read_data
initial begin
    #380; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h24000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Provide zero read data
    apply_read_data(128'h0, 1);
    
    // Check read data output
    check_rdata(128'h0, "REQ_READ_DATA_FORWARDING");
    
    $display("PASS: valid_zero_read_data");
end

// Test 21: [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
initial begin
    #400; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h25000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Provide nonzero read data
    apply_read_data(128'hDEAD_BEEF_CAFE_F00D, 1);
    
    // Check read data output
    check_rdata(128'hDEAD_BEEF_CAFE_F00D, "REQ_READ_DATA_FORWARDING");
    
    $display("PASS: valid_nonzero_read_data");
end

// Test 22: [REQ_BUSY_READING_STATE] busy_reading_set
initial begin
    #420; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h26000);
    
    // Check busy reading is set (valid high, write low)
    check_outputs(128'h0, 16'hFFFF, 32'h26000, 0, 1, 1, "REQ_BUSY_READING_STATE");
    
    $display("PASS: busy_reading_set");
end

// Test 23: [REQ_BUSY_READING_STATE] busy_reading_clear
initial begin
    #440; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h27000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Provide read data
    apply_read_data(128'h1234, 1);
    
    // Check busy reading is cleared
    check_outputs(128'h0, 16'hFFFF, 32'h27000, 0, 1, 0, "REQ_BUSY_READING_STATE");
    
    $display("PASS: busy_reading_clear");
end

// Test 24: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
initial begin
    #460; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h28000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Check wait_rdata is set (valid suppressed)
    check_outputs(128'h0, 16'hFFFF, 32'h28000, 0, 0, 0, "REQ_WAIT_RDATA_VALID_STATE");
    
    $display("PASS: wait_rdata_set");
end

// Test 25: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
initial begin
    #480; // Wait for previous tests
    reset_dut();
    
    // Read request
    apply_request(1, 0, 128'h0, 16'h0, 32'h29000);
    
    // Accept read request
    apply_acceptance(1);
    
    // Provide read data
    apply_read_data(128'h5678, 1);
    
    // Check wait_rdata is cleared
    check_outputs(128'h0, 16'hFFFF, 32'h29000, 0, 1, 0, "REQ_WAIT_RDATA_VALID_STATE");
    
    $display("PASS: wait_rdata_clear");
end

// Final test completion
initial begin
    #500;
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

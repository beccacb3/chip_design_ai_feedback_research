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

// Testbench signals
logic [127:0] expected_rdata;
logic expected_ack;
logic expected_valid;
logic expected_write;
logic [127:0] expected_wdata;
logic [15:0] expected_be;
logic [31:0] expected_addr;

// Internal state tracking
logic [1:0] wbuf_used;
logic [1:0] wbuf_wp;
logic [1:0] wbuf_rp;
logic [127:0] wbuf_wdata [2];
logic [31:0] wbuf_addr [2];
logic [15:0] wbuf_be [2];
logic [1:0] wbuf_write;
logic busy_reading;
logic wait_rdata_valid;
logic ack_owed;

// Task to apply reset (initialize via legal operations)
task apply_reset();
    begin
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        // Initialize internal state tracking
        wbuf_used = 0;
        wbuf_wp = 0;
        wbuf_rp = 0;
        wbuf_write = 0;
        busy_reading = 0;
        wait_rdata_valid = 0;
        ack_owed = 0;
    end
endtask

// Task to drive a request
task drive_request(input logic write, input logic [127:0] wdata, 
                   input logic [15:0] be, input logic [31:0] addr);
    begin
        @(negedge i_clk);
        i_req = 1;
        i_write = write;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        i_req = 0;
    end
endtask

// Task to check outputs
task check_outputs();
    begin
        if (o_ack !== expected_ack) $fatal(1, "FAIL: o_ack mismatch. Expected %0b, got %0b", expected_ack, o_ack);
        if (o_valid !== expected_valid) $fatal(1, "FAIL: o_valid mismatch. Expected %0b, got %0b", expected_valid, o_valid);
        if (o_write !== expected_write) $fatal(1, "FAIL: o_write mismatch. Expected %0b, got %0b", expected_write, o_write);
        if (o_wdata !== expected_wdata) $fatal(1, "FAIL: o_wdata mismatch. Expected %0h, got %0h", expected_wdata, o_wdata);
        if (o_be !== expected_be) $fatal(1, "FAIL: o_be mismatch. Expected %0h, got %0h", expected_be, o_be);
        if (o_addr !== expected_addr) $fatal(1, "FAIL: o_addr mismatch. Expected %0h, got %0h", expected_addr, o_addr);
        if (o_rdata !== expected_rdata) $fatal(1, "FAIL: o_rdata mismatch. Expected %0h, got %0h", expected_rdata, o_rdata);
    end
endtask

// Task to update expected state after clock edge
task update_expected();
    begin
        // Update internal state based on operations
        if (busy_reading && i_rdata_valid) begin
            busy_reading = 0;
            wait_rdata_valid = 0;
            expected_ack = 1;
            expected_rdata = i_rdata;
        end else begin
            expected_ack = 0;
        end
        
        if (ack_owed && !i_req && o_ack) begin
            ack_owed = 0;
        end
        
        if (i_req && i_write && (wbuf_used < 2)) begin
            // Push write request
            wbuf_wdata[wbuf_wp] = i_wdata;
            wbuf_addr[wbuf_wp] = i_addr;
            wbuf_be[wbuf_wp] = i_be;
            wbuf_write[wbuf_wp] = 1;
            wbuf_wp = wbuf_wp + 1;
            wbuf_used = wbuf_used + 1;
            if (!o_ack) ack_owed = 1;
        end else if (i_req && !i_write) begin
            // Read request
            busy_reading = 1;
            wait_rdata_valid = 1;
        end
        
        if (o_valid && !o_write && i_accepted) begin
            wait_rdata_valid = 1;
        end
        
        if (wbuf_used > 0 && o_valid && i_accepted) begin
            // Pop
            wbuf_rp = wbuf_rp + 1;
            wbuf_used = wbuf_used - 1;
        end
    end
endtask

// Task to compute expected outputs
task compute_expected();
    begin
        if (wbuf_used > 0) begin
            // Output from buffer
            expected_write = wbuf_write[wbuf_rp];
            expected_wdata = wbuf_wdata[wbuf_rp];
            expected_be = wbuf_be[wbuf_rp];
            expected_addr = wbuf_addr[wbuf_rp];
        end else begin
            // Direct output
            expected_write = i_write;
            expected_wdata = i_wdata;
            expected_be = i_write ? i_be : 16'hffff;
            expected_addr = i_addr;
        end
        
        expected_valid = (wbuf_used > 0 || i_req) && !wait_rdata_valid;
        
        if (i_req && i_write && wbuf_used == 0) begin
            expected_ack = 1;
        end else if (busy_reading && i_rdata_valid) begin
            expected_ack = 1;
        end else if (ack_owed && !i_req && o_ack) begin
            expected_ack = 1;
        end else begin
            expected_ack = 0;
        end
    end
endtask

// Main test sequence
initial begin
    // Initialize
    apply_reset();
    
    // Test 1: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
    $display("Test: write_request_with_buffer_space");
    drive_request(1, 128'hDEAD_BEEF, 16'hFFFF, 32'h0000_1000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 2: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
    $display("Test: write_request_buffer_one_slot");
    drive_request(1, 128'hCAFE_F00D, 16'h00FF, 32'h0000_2000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 3: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
    $display("Test: write_request_buffer_full");
    drive_request(1, 128'h1234_5678, 16'hFF00, 32'h0000_3000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 4: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
    $display("Test: pop_buffered_request");
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_accepted = 0;
    
    // Test 5: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
    $display("Test: pop_with_multiple_buffered");
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_accepted = 0;
    
    // Test 6: [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
    $display("Test: simultaneous_push_pop");
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA_BBBB;
    i_be = 16'h0F0F;
    i_addr = 32'h0000_4000;
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_req = 0;
    i_accepted = 0;
    
    // Test 7: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
    $display("Test: ack_owed_set");
    // Buffer is full, so push will set ack_owed
    drive_request(1, 128'h1111_2222, 16'hFFFF, 32'h0000_5000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 8: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
    $display("Test: ack_owed_clear");
    // Pop to clear ack_owed
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_accepted = 0;
    
    // Test 9: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer
    $display("Test: output_from_buffer");
    // Buffer should have entries
    compute_expected();
    check_outputs();
    
    // Test 10: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
    $display("Test: output_direct_write");
    // Empty buffer, direct write
    drive_request(1, 128'hABCD_EF01, 16'h00FF, 32'h0000_6000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 11: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
    $display("Test: output_direct_read");
    // Empty buffer, direct read
    drive_request(0, 128'h0, 16'h0, 32'h0000_7000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 12: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
    $display("Test: ack_direct_write");
    // Direct write should have ack
    drive_request(1, 128'h1234_ABCD, 16'hFFFF, 32'h0000_8000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 13: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
    $display("Test: ack_read_data_valid");
    // Read request, then provide data
    drive_request(0, 128'h0, 16'h0, 32'h0000_9000);
    #1;
    @(negedge i_clk);
    i_rdata = 128'hFEED_FACE;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_rdata_valid = 0;
    
    // Test 14: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
    $display("Test: ack_owed_pop");
    // Fill buffer to create ack_owed
    drive_request(1, 128'h1111_1111, 16'hFFFF, 32'h0000_A000);
    drive_request(1, 128'h2222_2222, 16'hFFFF, 32'h0000_B000);
    drive_request(1, 128'h3333_3333, 16'hFFFF, 32'h0000_C000);
    #1;
    // Pop to satisfy ack_owed
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_accepted = 0;
    
    // Test 15: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
    $display("Test: valid_with_buffered");
    compute_expected();
    check_outputs();
    
    // Test 16: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
    $display("Test: valid_with_new_request");
    drive_request(1, 128'h4444_4444, 16'hFFFF, 32'h0000_D000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 17: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
    $display("Test: valid_suppressed_waiting_rdata");
    // Read request to set wait_rdata_valid
    drive_request(0, 128'h0, 16'h0, 32'h0000_E000);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 18: [REQ_READ_DATA_FORWARDING] valid_zero_read_data
    $display("Test: valid_zero_read_data");
    @(negedge i_clk);
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_rdata_valid = 0;
    
    // Test 19: [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
    $display("Test: valid_nonzero_read_data");
    drive_request(0, 128'h0, 16'h0, 32'h0000_F000);
    #1;
    @(negedge i_clk);
    i_rdata = 128'hDEAD_BEEF_CAFE_F00D;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_rdata_valid = 0;
    
    // Test 20: [REQ_BUSY_READING_STATE] busy_reading_set
    $display("Test: busy_reading_set");
    drive_request(0, 128'h0, 16'h0, 32'h0000_1111);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 21: [REQ_BUSY_READING_STATE] busy_reading_clear
    $display("Test: busy_reading_clear");
    @(negedge i_clk);
    i_rdata = 128'h1234_5678;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_rdata_valid = 0;
    
    // Test 22: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
    $display("Test: wait_rdata_set");
    drive_request(0, 128'h0, 16'h0, 32'h0000_2222);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 23: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
    $display("Test: wait_rdata_clear");
    @(negedge i_clk);
    i_rdata = 128'h8765_4321;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    i_rdata_valid = 0;
    
    // Test 24: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
    $display("Test: buffered_read_request");
    // Fill buffer with writes, then add read
    drive_request(1, 128'hAAAA_AAAA, 16'hFFFF, 32'h0000_3333);
    drive_request(1, 128'hBBBB_BBBB, 16'hFFFF, 32'h0000_4444);
    drive_request(0, 128'h0, 16'h0, 32'h0000_5555);
    #1;
    compute_expected();
    check_outputs();
    update_expected();
    
    // Test 25: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
    $display("Test: buffered_write_request");
    // Verify buffered write is output correctly
    compute_expected();
    check_outputs();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

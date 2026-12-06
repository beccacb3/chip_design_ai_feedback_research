`timescale 1ns/1ps

module tb_REQ_VALID_OUTPUT_CONTROL;
    // DUT signals
    logic i_clk = 0;
    logic i_req = 0;
    logic i_write = 0;
    logic [127:0] i_wdata = 0;
    logic [15:0] i_be = 0;
    logic [31:0] i_addr = 0;
    logic [127:0] o_rdata;
    logic o_ack;
    logic o_valid;
    logic i_accepted = 0;
    logic o_write;
    logic [127:0] o_wdata;
    logic [15:0] o_be;
    logic [31:0] o_addr;
    logic [127:0] i_rdata = 0;
    logic i_rdata_valid = 0;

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

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Test state
    int test_count = 0;

    // Task to apply a request
    task apply_request(input logic write, input logic [127:0] wdata, 
                      input logic [15:0] be, input logic [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = write;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(negedge i_clk);
        i_req = 0;
    endtask

    // Task to wait for ack with timeout
    task wait_for_ack();
        int timeout_count = 0;
        while (o_ack !== 1) begin
            @(negedge i_clk);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] Timeout waiting for o_ack");
            end
        end
        @(negedge i_clk);
    endtask

    // Task to check o_valid
    task check_valid(input logic expected, input string scenario);
        if (o_valid !== expected) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] %s: o_valid = %b, expected %b", 
                   scenario, o_valid, expected);
        end
    endtask

    // Task to pulse i_accepted
    task pulse_accepted();
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
    endtask

    // Task to complete a write transaction (apply request, accept, wait for ack)
    task complete_write(input logic [127:0] wdata, input logic [15:0] be, input logic [31:0] addr);
        apply_request(1, wdata, be, addr);
        // Wait for the request to be visible on outputs
        @(negedge i_clk);
        // Pulse accepted to complete the transaction
        pulse_accepted();
        wait_for_ack();
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        @(negedge i_clk);
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;

        // Test 1: valid_with_buffered - buffer has a request, o_valid should be high
        // Apply a write request and accept it to complete the transaction
        complete_write(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hFFFF, 32'h0000_1000);
        
        // Now buffer has 1 entry, o_valid should be high
        check_valid(1, "valid_with_buffered");
        
        // Test 2: valid_with_new_request - new request while buffer has space
        // Apply a new write request
        @(negedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_2000;
        @(negedge i_clk);
        // o_valid should be high with new request
        check_valid(1, "valid_with_new_request");
        i_req = 0;
        
        // Test 3: valid_suppressed_waiting_rdata - read request in progress
        // First drain the first buffered write
        pulse_accepted();
        wait_for_ack();
        
        // Now issue a read request
        apply_request(0, 128'h0, 16'h0, 32'h0000_3000);
        // Wait for the read request to be accepted
        @(negedge i_clk);
        pulse_accepted();
        // Wait for the read to be accepted (o_ack may not be asserted for reads until data valid)
        // Instead, wait for the DUT to enter waiting state
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Now we're waiting for read data, o_valid should be low
        check_valid(0, "valid_suppressed_waiting_rdata");
        
        // Provide read data
        @(negedge i_clk);
        i_rdata = 128'hA5A5_A5A5_5A5A_5A5A_A5A5_A5A5_5A5A_5A5A;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata_valid = 0;
        // Wait for ack for the read
        wait_for_ack();
        
        // After read completes, o_valid should be low (no pending requests)
        check_valid(0, "valid_after_read_complete");
        
        // Test 4: valid_with_buffered after read - buffer should have the second write
        // The second write from test 2 should still be in buffer
        check_valid(1, "valid_with_buffered_after_read");
        
        // Drain the buffer
        pulse_accepted();
        wait_for_ack();
        
        // Now buffer should be empty, o_valid should be low
        check_valid(0, "valid_empty_buffer");
        
        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        $finish;
    end

    // Monitor for unexpected failures
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] Test timeout");
    end

endmodule

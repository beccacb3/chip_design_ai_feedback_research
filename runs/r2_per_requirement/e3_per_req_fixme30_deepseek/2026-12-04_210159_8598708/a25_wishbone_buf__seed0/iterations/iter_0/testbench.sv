`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_REQUEST_BUFFERING =====
module tb_REQ_WRITE_REQUEST_BUFFERING;
    reg __req_done = 1'b0;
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
    int test_num = 0;
    logic [127:0] expected_wdata [2];
    logic [31:0] expected_addr [2];
    logic [15:0] expected_be [2];
    logic [1:0] expected_write;
    logic [1:0] expected_rp = 0;
    logic [1:0] expected_wp = 0;
    logic [1:0] expected_used = 0;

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

    // Task to check buffered request at read pointer
    task check_buffered_request(input int idx, input string scenario);
        if (expected_write[idx] !== o_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_write mismatch at buffer idx %0d, expected %0b got %0b", 
                   scenario, idx, expected_write[idx], o_write); end
        end
        if (expected_wdata[idx] !== o_wdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_wdata mismatch at buffer idx %0d", scenario, idx); end
        end
        if (expected_addr[idx] !== o_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_addr mismatch at buffer idx %0d", scenario, idx); end
        end
        if (expected_be[idx] !== o_be) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_be mismatch at buffer idx %0d", scenario, idx); end
        end
    endtask

    // Task to check buffer state
    task check_buffer_state(input string scenario);
        if (expected_used !== dut.wbuf_used_r) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: wbuf_used_r mismatch, expected %0d got %0d", 
                   scenario, expected_used, dut.wbuf_used_r); end
        end
        if (expected_wp !== dut.wbuf_wp_r) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: wbuf_wp_r mismatch, expected %0d got %0d", 
                   scenario, expected_wp, dut.wbuf_wp_r); end
        end
        if (expected_rp !== dut.wbuf_rp_r) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: wbuf_rp_r mismatch, expected %0d got %0d", 
                   scenario, expected_rp, dut.wbuf_rp_r); end
        end
    endtask

    // Task to push a request into expected buffer
    task push_expected(input logic write, input logic [127:0] wdata, 
                      input logic [15:0] be, input logic [31:0] addr);
        expected_wdata[expected_wp] = wdata;
        expected_addr[expected_wp] = addr;
        expected_be[expected_wp] = be;
        expected_write[expected_wp] = write;
        expected_wp = expected_wp + 1;
        expected_used = expected_used + 1;
    endtask

    // Task to pop from expected buffer
    task pop_expected();
        expected_rp = expected_rp + 1;
        expected_used = expected_used - 1;
    endtask

    // Test 1: write_request_with_buffer_space
    task test_write_request_with_buffer_space();
        test_num++;
        $display("Test %0d: write_request_with_buffer_space", test_num);
        
        // Reset state
        expected_wp = 0;
        expected_rp = 0;
        expected_used = 0;
        
        // Apply write request
        apply_request(1, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 
                     16'hF0F0, 32'h0000_1000);
        
        // Check that request was buffered
        push_expected(1, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 
                     16'hF0F0, 32'h0000_1000);
        
        @(negedge i_clk);
        check_buffer_state("write_request_with_buffer_space");
        check_buffered_request(0, "write_request_with_buffer_space");
        
        // Check o_valid and o_ack behavior
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space: o_valid not asserted"); end
        end
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space: o_ack should be 0"); end
        end
    endtask

    // Test 2: write_request_buffer_one_slot
    task test_write_request_buffer_one_slot();
        test_num++;
        $display("Test %0d: write_request_buffer_one_slot", test_num);
        
        // Reset state
        expected_wp = 0;
        expected_rp = 0;
        expected_used = 0;
        
        // First write request
        apply_request(1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 
                     16'h00FF, 32'h0000_2000);
        push_expected(1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 
                     16'h00FF, 32'h0000_2000);
        
        @(negedge i_clk);
        check_buffer_state("write_request_buffer_one_slot_1");
        
        // Second write request
        apply_request(1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 
                     16'hFF00, 32'h0000_3000);
        push_expected(1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 
                     16'hFF00, 32'h0000_3000);
        
        @(negedge i_clk);
        check_buffer_state("write_request_buffer_one_slot_2");
        check_buffered_request(0, "write_request_buffer_one_slot_2");
        
        // Check that second request is buffered at wp=1
        if (dut.wbuf_wp_r !== 2'b10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot: wp should be 2"); end
        end
    endtask

    // Test 3: write_request_buffer_full
    task test_write_request_buffer_full();
        test_num++;
        $display("Test %0d: write_request_buffer_full", test_num);
        
        // Reset state
        expected_wp = 0;
        expected_rp = 0;
        expected_used = 0;
        
        // Fill buffer with two writes
        apply_request(1, 128'h0000_0000_0000_0000_0000_0000_0000_0001, 
                     16'h0001, 32'h0000_4000);
        push_expected(1, 128'h0000_0000_0000_0000_0000_0000_0000_0001, 
                     16'h0001, 32'h0000_4000);
        
        @(negedge i_clk);
        check_buffer_state("write_request_buffer_full_1");
        
        apply_request(1, 128'h0000_0000_0000_0000_0000_0000_0000_0002, 
                     16'h0002, 32'h0000_5000);
        push_expected(1, 128'h0000_0000_0000_0000_0000_0000_0000_0002, 
                     16'h0002, 32'h0000_5000);
        
        @(negedge i_clk);
        check_buffer_state("write_request_buffer_full_2");
        
        // Try to push third write - should not be accepted
        apply_request(1, 128'h0000_0000_0000_0000_0000_0000_0000_0003, 
                     16'h0004, 32'h0000_6000);
        
        @(negedge i_clk);
        // Buffer should still be full
        if (expected_used !== 2'b10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full: buffer should be full"); end
        end
        check_buffer_state("write_request_buffer_full_3");
        
        // Check that the third request was not buffered
        if (dut.wbuf_wdata_r[0] === 128'h0000_0000_0000_0000_0000_0000_0000_0003) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full: third request should not be buffered"); end
        end
    endtask

    // Test 4: buffered_read_request
    task test_buffered_read_request();
        test_num++;
        $display("Test %0d: buffered_read_request", test_num);
        
        // Reset state
        expected_wp = 0;
        expected_rp = 0;
        expected_used = 0;
        
        // Apply read request
        apply_request(0, 128'h0, 16'h0, 32'h0000_7000);
        
        // Read request should be buffered
        push_expected(0, 128'h0, 16'h0, 32'h0000_7000);
        
        @(negedge i_clk);
        check_buffer_state("buffered_read_request");
        check_buffered_request(0, "buffered_read_request");
        
        // Check o_write is 0 for read
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: o_write should be 0"); end
        end
    endtask

    // Test 5: buffered_write_request
    task test_buffered_write_request();
        test_num++;
        $display("Test %0d: buffered_write_request", test_num);
        
        // Reset state
        expected_wp = 0;
        expected_rp = 0;
        expected_used = 0;
        
        // Apply write request
        apply_request(1, 128'hCAFE_F00D_DEAD_BEEF_1234_5678_9ABC_DEF0, 
                     16'hABCD, 32'h0000_8000);
        
        // Write request should be buffered
        push_expected(1, 128'hCAFE_F00D_DEAD_BEEF_1234_5678_9ABC_DEF0, 
                     16'hABCD, 32'h0000_8000);
        
        @(negedge i_clk);
        check_buffer_state("buffered_write_request");
        check_buffered_request(0, "buffered_write_request");
        
        // Check o_write is 1 for write
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_write should be 1"); end
        end
    endtask

    // Main test flow
    initial begin
        // Initialize DUT
        @(negedge i_clk);
        
        // Run all tests
        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BUFFER_POP_FORWARDING =====
module tb_REQ_BUFFER_POP_FORWARDING;
    reg __req_done = 1'b0;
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

    // Clock generation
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
    logic [127:0] expected_wdata;
    logic [15:0] expected_be;
    logic [31:0] expected_addr;
    logic expected_write;
    int test_count = 0;

    // Task to apply a write request
    task apply_write_request(input [127:0] wdata, input [15:0] be, input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    endtask

    // Task to accept a request on the bus
    task accept_bus_request();
        @(negedge i_clk);
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
    endtask

    // Task to check output matches expected
    task check_outputs(input [127:0] exp_wdata, input [15:0] exp_be, input [31:0] exp_addr, input exp_write);
        if (o_wdata !== exp_wdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected %h, got %h", exp_wdata, o_wdata); end
        end
        if (o_be !== exp_be) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected %h, got %h", exp_be, o_be); end
        end
        if (o_addr !== exp_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch. Expected %h, got %h", exp_addr, o_addr); end
        end
        if (o_write !== exp_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch. Expected %b, got %b", exp_write, o_write); end
        end
    endtask

    // Test 1: pop_buffered_request
    // Push one write request, then accept it and verify it's popped
    initial begin
        // Wait for reset
        @(negedge i_clk);
        #1;
        
        // Push first write request
        apply_write_request(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_1000);
        
        // Check that the request is buffered and output is valid
        #1;
        if (!o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be high after buffering write request"); end
        end
        check_outputs(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_1000, 1'b1);
        
        // Accept the request on the bus
        accept_bus_request();
        
        // Check that o_ack is asserted
        #1;
        if (!o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_ack should be high after accepting buffered request"); end
        end
        
        // After acceptance, the buffer should be empty
        // Check that o_valid goes low (no more buffered requests)
        @(negedge i_clk);
        #1;
        if (o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping the only buffered request"); end
        end
        
        test_count++;
        $display("Test 1 (pop_buffered_request) passed");
    end

    // Test 2: pop_with_multiple_buffered
    // Push two write requests, accept first, verify second is forwarded
    initial begin
        // Wait for test 1 to complete
        @(posedge i_clk);
        #1;
        
        // Push first write request
        apply_write_request(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000);
        
        // Push second write request (buffer should have 2 entries now)
        apply_write_request(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hF0F0, 32'h0000_3000);
        
        // Check that first request is being output
        #1;
        if (!o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be high with buffered requests"); end
        end
        check_outputs(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000, 1'b1);
        
        // Accept first request
        accept_bus_request();
        
        // After acceptance, second request should be forwarded
        #1;
        if (!o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should remain high with second buffered request"); end
        end
        check_outputs(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hF0F0, 32'h0000_3000, 1'b1);
        
        // Accept second request
        accept_bus_request();
        
        // Buffer should now be empty
        @(negedge i_clk);
        #1;
        if (o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping all buffered requests"); end
        end
        
        test_count++;
        $display("Test 2 (pop_with_multiple_buffered) passed");
    end

    // Test 3: FIFO order with 2 entries
    // Verify that requests are popped in FIFO order
    initial begin
        // Wait for test 2 to complete
        @(posedge i_clk);
        #1;
        
        // Push two write requests
        apply_write_request(128'h0000_0000_0000_0000_0000_0000_0000_0001, 16'h0001, 32'h0000_4000);
        apply_write_request(128'h0000_0000_0000_0000_0000_0000_0000_0002, 16'h0002, 32'h0000_5000);
        
        // Accept first request
        accept_bus_request();
        
        // Verify second request is now output
        #1;
        check_outputs(128'h0000_0000_0000_0000_0000_0000_0000_0002, 16'h0002, 32'h0000_5000, 1'b1);
        
        // Accept second request
        accept_bus_request();
        
        test_count++;
        $display("Test 3 (FIFO order) passed");
    end

    // Test 4: Pop with read request in progress
    // Verify that write buffer pop still works when read is in progress
    initial begin
        // Wait for test 3 to complete
        @(posedge i_clk);
        #1;
        
        // Start a read request
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_6000;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        i_req = 0;
        
        // Accept the read request
        accept_bus_request();
        
        // While waiting for read data, push a write request
        apply_write_request(128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444, 16'hFFFF, 32'h0000_7000);
        
        // Accept the write request
        accept_bus_request();
        
        // Verify write request was popped
        #1;
        if (o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping write request"); end
        end
        
        // Complete the read
        @(negedge i_clk);
        i_rdata = 128'hDEAD_BEEF;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        i_rdata_valid = 0;
        
        test_count++;
        $display("Test 4 (pop with read in progress) passed");
    end

    // Test 5: Multiple pops with continuous acceptance
    // Push 2 requests, accept both back-to-back
    initial begin
        // Wait for test 4 to complete
        @(posedge i_clk);
        #1;
        
        // Push two write requests
        apply_write_request(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hAAAA, 32'h0000_8000);
        apply_write_request(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hBBBB, 32'h0000_9000);
        
        // Accept first request
        accept_bus_request();
        
        // Accept second request immediately
        accept_bus_request();
        
        // Buffer should be empty
        @(negedge i_clk);
        #1;
        if (o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping all requests"); end
        end
        
        test_count++;
        $display("Test 5 (multiple pops) passed");
    end

    // Final check
    initial begin
        // Wait for all tests to complete
        #100;
        if (test_count < 5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Not all tests completed. Expected 5, got %0d", test_count); end
        end
        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SIMULTANEOUS_PUSH_POP =====
module tb_REQ_SIMULTANEOUS_PUSH_POP;
    reg __req_done = 1'b0;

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
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

// Test stimulus
initial begin
    // Initialize signals
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
    
    // Wait for reset/initialization
    @(posedge i_clk);
    @(posedge i_clk);
    
    // Test 1: Fill buffer with first write request
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_1000;
    i_accepted = 0;
    @(posedge i_clk);
    i_req = 0;
    
    // Check first write is buffered
    if (o_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First write not acknowledged"); end
    end
    
    // Wait for buffer to be ready for second write
    @(posedge i_clk);
    @(posedge i_clk);
    
    // Test 2: Simultaneous push and pop
    // Push second write while first is being popped (accepted)
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
    i_be = 16'h0F0F;
    i_addr = 32'h0000_2000;
    i_accepted = 1;  // Accept the first buffered request (pop)
    @(posedge i_clk);
    
    // Check that second write is acknowledged (pushed)
    if (o_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second write not acknowledged during simultaneous push/pop"); end
    end
    
    // Check that the first request is being output (popped)
    if (o_addr !== 32'h0000_1000) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong address during pop, expected 0x00001000, got 0x%08h", o_addr); end
    end
    if (o_wdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong data during pop"); end
    end
    if (o_write !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong write signal during pop"); end
    end
    
    // Clear stimulus
    i_req = 0;
    i_accepted = 0;
    
    // Wait for the popped request to complete
    @(posedge i_clk);
    @(posedge i_clk);
    
    // Test 3: Verify buffer still has one entry (the second write)
    // Try to push a third write - should be accepted since buffer has space
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
    i_be = 16'h00FF;
    i_addr = 32'h0000_3000;
    i_accepted = 0;
    @(posedge i_clk);
    i_req = 0;
    
    if (o_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third write not acknowledged, buffer may be full"); end
    end
    
    // Now try to push a fourth write - should fail (buffer full)
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h9999_8888_7777_6666_5555_4444_3333_2222;
    i_be = 16'hF0F0;
    i_addr = 32'h0000_4000;
    i_accepted = 0;
    @(posedge i_clk);
    i_req = 0;
    
    if (o_ack !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Fourth write should not be acknowledged (buffer full)"); end
    end
    
    // Test 4: Verify simultaneous push/pop with buffer full
    // Pop one entry and push another simultaneously
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
    i_be = 16'hAAAA;
    i_addr = 32'h0000_5000;
    i_accepted = 1;  // Pop the oldest entry
    @(posedge i_clk);
    i_req = 0;
    i_accepted = 0;
    
    if (o_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Write during full-buffer simultaneous push/pop not acknowledged"); end
    end
    
    // Verify the popped entry was the second write
    if (o_addr !== 32'h0000_2000) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong address during full-buffer pop, expected 0x00002000, got 0x%08h", o_addr); end
    end
    
    // Test 5: Verify buffer state after operations
    // Should have 2 entries now (third and fourth writes)
    // Try to push another - should fail
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hFFFF_0000_FFFF_0000_FFFF_0000_FFFF_0000;
    i_be = 16'h5555;
    i_addr = 32'h0000_6000;
    i_accepted = 0;
    @(posedge i_clk);
    i_req = 0;
    
    if (o_ack !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer should be full, write should not be acknowledged"); end
    end
    
    // Test 6: Final simultaneous push/pop to verify count remains stable
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F;
    i_be = 16'h00FF;
    i_addr = 32'h0000_7000;
    i_accepted = 1;  // Pop one, push one
    @(posedge i_clk);
    i_req = 0;
    i_accepted = 0;
    
    if (o_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Final simultaneous push/pop write not acknowledged"); end
    end
    
    // Verify the popped entry
    if (o_addr !== 32'h0000_3000) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong address in final pop, expected 0x00003000, got 0x%08h", o_addr); end
    end
    
    // Wait for all operations to settle
    repeat (4) @(posedge i_clk);
    
    $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Monitor for unexpected behavior
always @(posedge i_clk) begin
    // Check that o_valid is never asserted incorrectly
    if (o_valid && !o_ack) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid asserted without o_ack"); end
    end
end

endmodule

// ===== Requirement Group: REQ_ACK_OWED_MANAGEMENT =====
module tb_REQ_ACK_OWED_MANAGEMENT;
    reg __req_done = 1'b0;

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

// Test control
int test_count = 0;

// Task to apply a write request
task apply_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
endtask

// Task to apply a read request
task apply_read(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
endtask

// Task to wait for ack
task wait_for_ack();
    wait(o_ack == 1);
    @(negedge i_clk);
endtask

// Task to check ack_owed behavior
task check_ack_owed_set();
    $display("Checking ack_owed_set scenario...");
    
    // Reset state by ensuring buffer is empty
    // First, drain any pending operations
    repeat(10) @(negedge i_clk);
    
    // Apply a write request when buffer is empty
    // This should push to buffer and set ack_owed
    apply_write(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_1000);
    
    // Check that ack is not immediately asserted (buffer not empty, no pop)
    @(negedge i_clk);
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 0 after buffering write"); end
    end
    
    // Now pop the buffer by asserting i_accepted
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // After pop, ack should be asserted (ack_owed cleared)
    @(negedge i_clk);
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 1 after pop"); end
    end
    
    // Wait for ack to deassert
    wait_for_ack();
    
    $display("ack_owed_set scenario passed");
endtask

task check_ack_owed_clear();
    $display("Checking ack_owed_clear scenario...");
    
    // Reset state
    repeat(10) @(negedge i_clk);
    
    // Apply a write request
    apply_write(128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210, 16'h0F0F, 32'h2000_0000);
    
    // Pop the buffer
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is asserted
    @(negedge i_clk);
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should be 1 after pop"); end
    end
    
    // Now apply a new request while ack is asserted
    // This should not set ack_owed again
    apply_write(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'h3000_0000);
    
    // Check that ack is still asserted (new write directly acknowledged)
    @(negedge i_clk);
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should remain 1 for new write"); end
    end
    
    // Wait for ack to deassert
    wait_for_ack();
    
    $display("ack_owed_clear scenario passed");
endtask

// Main test sequence
initial begin
    $display("Starting REQ_ACK_OWED_MANAGEMENT tests...");
    
    // Wait for reset
    repeat(5) @(negedge i_clk);
    
    // Test ack_owed_set
    check_ack_owed_set();
    
    // Test ack_owed_clear
    check_ack_owed_clear();
    
    // Additional corner case: multiple writes to fill buffer
    $display("Checking buffer full scenario...");
    repeat(10) @(negedge i_clk);
    
    // Fill buffer with two writes
    apply_write(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'h4000_0000);
    apply_write(128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'hFFFF, 32'h4000_0010);
    
    // Check buffer is full (ack should not be asserted)
    @(negedge i_clk);
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: o_ack should be 0 when buffer is full"); end
    end
    
    // Pop first entry
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is asserted for first entry
    @(negedge i_clk);
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: o_ack should be 1 after first pop"); end
    end
    
    // Wait for ack to deassert
    wait_for_ack();
    
    // Pop second entry
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is asserted for second entry
    @(negedge i_clk);
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: o_ack should be 1 after second pop"); end
    end
    
    wait_for_ack();
    
    $display("Buffer full scenario passed");
    
    // Test read request doesn't affect ack_owed
    $display("Checking read request doesn't set ack_owed...");
    repeat(10) @(negedge i_clk);
    
    apply_read(32'h5000_0000);
    
    // Check ack is not asserted for read
    @(negedge i_clk);
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] read_req: o_ack should be 0 for read request"); end
    end
    
    // Complete read
    @(negedge i_clk);
    i_rdata_valid = 1;
    i_rdata = 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;
    @(negedge i_clk);
    i_rdata_valid = 0;
    
    // Check ack is asserted for read completion
    @(negedge i_clk);
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] read_req: o_ack should be 1 after read data valid"); end
    end
    
    wait_for_ack();
    
    $display("Read request scenario passed");
    
    // All tests passed
    $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #100000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test timeout"); end
end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT =====
module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;
    reg __req_done = 1'b0;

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

// Testbench control
initial begin
    // Initialize inputs
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 0;
    
    // Wait for reset/initialization
    @(posedge i_clk);
    #1;
    
    // Test 1: output_direct_write - buffer empty, write request
    test_direct_write();
    
    // Test 2: output_direct_read - buffer empty, read request
    test_direct_read();
    
    // Test 3: output_from_buffer - buffer non-empty, write request buffered
    test_output_from_buffer();
    
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Task: Test direct write output when buffer is empty
task test_direct_write();
    // Drive write request
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEF_CAFEBABE_12345678_9ABCDEF0;
    i_be = 16'hA5A5;
    i_addr = 32'h12345678;
    i_accepted = 0;
    
    // Sample at next posedge
    @(posedge i_clk);
    #1;
    
    // Check outputs directly reflect inputs
    if (o_wdata !== i_wdata) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_wdata mismatch. Expected %h, got %h", i_wdata, o_wdata); end
    end
    if (o_write !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_write not high"); end
    end
    if (o_addr !== i_addr) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_addr mismatch. Expected %h, got %h", i_addr, o_addr); end
    end
    if (o_be !== i_be) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_be mismatch. Expected %h, got %h", i_be, o_be); end
    end
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
endtask

// Task: Test direct read output when buffer is empty
task test_direct_read();
    // Drive read request
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'hABCDEF01;
    i_accepted = 0;
    
    // Sample at next posedge
    @(posedge i_clk);
    #1;
    
    // Check outputs - for read, o_write should be 0, o_be should be all ones
    if (o_write !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_write not low"); end
    end
    if (o_addr !== i_addr) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_addr mismatch. Expected %h, got %h", i_addr, o_addr); end
    end
    if (o_be !== 16'hFFFF) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_be not all ones. Expected ffff, got %h", o_be); end
    end
    if (o_wdata !== 128'h0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_wdata should be 0"); end
    end
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
endtask

// Task: Test output from buffer when buffer is non-empty
task test_output_from_buffer();
    logic [127:0] buffered_wdata;
    logic [15:0] buffered_be;
    logic [31:0] buffered_addr;
    
    // First, fill the buffer with a write request
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h11112222_33334444_55556666_77778888;
    i_be = 16'h0F0F;
    i_addr = 32'h55556666;
    i_accepted = 0;
    
    // Let the request be accepted and buffered
    @(posedge i_clk);
    #1;
    // Check that the request was accepted (o_ack should be high for buffered write)
    if (o_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer fill: o_ack not high"); end
    end
    
    // Store expected buffered values
    buffered_wdata = i_wdata;
    buffered_be = i_be;
    buffered_addr = i_addr;
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
    
    // Now drive a different request while buffer is non-empty
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAAAAAA_BBBBBBBB_CCCCCCCC_DDDDDDDD;
    i_be = 16'hF0F0;
    i_addr = 32'h77778888;
    i_accepted = 0;
    
    // Sample at next posedge
    @(posedge i_clk);
    #1;
    
    // Check that outputs reflect buffered request, not current input
    if (o_wdata !== buffered_wdata) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_wdata mismatch. Expected %h, got %h", buffered_wdata, o_wdata); end
    end
    if (o_write !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_write not high"); end
    end
    if (o_addr !== buffered_addr) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_addr mismatch. Expected %h, got %h", buffered_addr, o_addr); end
    end
    if (o_be !== buffered_be) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_be mismatch. Expected %h, got %h", buffered_be, o_be); end
    end
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
endtask

endmodule

// ===== Requirement Group: REQ_ACKNOWLEDGMENT_GENERATION =====
module tb_REQ_ACKNOWLEDGMENT_GENERATION;
    reg __req_done = 1'b0;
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

    // Test control
    initial begin
        // Reset state
        @(posedge i_clk);
        i_req = 0;
        i_write = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        
        // Test 1: ack_direct_write - Write request accepted directly (buffer empty)
        begin
            // Drive write request
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_1000;
            
            // Wait for ack
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write ack not asserted"); end
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write ack not deasserted"); end
            end
        end
        
        // Test 2: ack_read_data_valid - Read request ack when data becomes valid
        begin
            // Issue read request
            @(negedge i_clk);
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_2000;
            
            // Wait for request to be accepted
            @(posedge i_clk);
            @(negedge i_clk);
            i_req = 0;
            
            // Simulate bus accepting the read
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Provide read data
            @(negedge i_clk);
            i_rdata = 128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210;
            i_rdata_valid = 1;
            
            // Check ack
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read data valid ack not asserted"); end
            end
            
            // Clear read data valid
            @(negedge i_clk);
            i_rdata_valid = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read ack not deasserted"); end
            end
        end
        
        // Test 3: ack_owed_pop - Acknowledgment owed when buffer full, satisfied by pop
        begin
            // Fill buffer with two write requests
            // First write
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1111_1111_2222_2222_3333_3333_4444_4444;
            i_be = 16'h00FF;
            i_addr = 32'h0000_3000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] First write ack not asserted"); end
            end
            
            // Second write (buffer now has 1 entry)
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h5555_5555_6666_6666_7777_7777_8888_8888;
            i_be = 16'hFF00;
            i_addr = 32'h0000_4000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second write ack not asserted"); end
            end
            
            // Third write - buffer should be full, ack should be delayed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC;
            i_be = 16'h0F0F;
            i_addr = 32'h0000_5000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed when buffer full"); end
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Now pop entries from buffer by accepting them on the bus
            // First pop
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check that ack is now asserted (owed ack satisfied by pop)
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack not asserted after pop"); end
            end
            
            // Second pop
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check ack deasserted after second pop
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all pops"); end
            end
        end
        
        // Test 4: Edge case - ack_owed_pop with read request interleaved
        begin
            // Fill buffer with one write
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_6000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Write ack not asserted in interleaved test"); end
            end
            
            // Second write to fill buffer
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
            i_be = 16'hAAAA;
            i_addr = 32'h0000_7000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second write ack not asserted in interleaved test"); end
            end
            
            // Third write - buffer full, ack owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
            i_be = 16'h5555;
            i_addr = 32'h0000_8000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed in interleaved test"); end
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop one entry
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check ack asserted (owed ack)
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack not asserted after pop in interleaved test"); end
            end
            
            // Now issue a read request while ack is still owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_9000;
            @(posedge i_clk);
            @(negedge i_clk);
            i_req = 0;
            
            // Accept read on bus
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Provide read data
            @(negedge i_clk);
            i_rdata = 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F;
            i_rdata_valid = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_rdata_valid = 0;
            
            // Check ack still asserted (read ack should be generated)
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read ack not asserted in interleaved test"); end
            end
            
            // Pop remaining entry
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check ack deasserted
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all operations in interleaved test"); end
            end
        end
        
        // Test 5: Multiple owed acks with multiple pops
        begin
            // Fill buffer with two writes
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_A000;
            @(posedge i_clk);
            @(negedge i_clk);
            
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_B000;
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Third write - buffer full, ack owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_C000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed in multi-owed test"); end
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop first entry - should assert ack
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] First owed ack not asserted in multi-owed test"); end
            end
            
            // Pop second entry - ack should still be asserted (second owed ack)
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second owed ack not asserted in multi-owed test"); end
            end
            
            // Pop third entry - ack should deassert
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all pops in multi-owed test"); end
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_VALID_OUTPUT_CONTROL =====
module tb_REQ_VALID_OUTPUT_CONTROL;
    reg __req_done = 1'b0;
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

    // Task to wait for ack
    task wait_for_ack();
        wait(o_ack == 1);
        @(negedge i_clk);
    endtask

    // Task to check o_valid
    task check_valid(input logic expected, input string scenario);
        if (o_valid !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] %s: o_valid = %b, expected %b", 
                   scenario, o_valid, expected); end
        end
    endtask

    // Test 1: valid_with_buffered - buffer has a request, o_valid should be high
    initial begin
        // Reset state
        @(negedge i_clk);
        i_req = 0;
        i_write = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        
        // Fill buffer with a write request
        apply_request(1, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hFFFF, 32'h0000_1000);
        wait_for_ack();
        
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
        // Wait for buffer to drain first
        // Accept the buffered write
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
        
        // Now issue a read request
        apply_request(0, 128'h0, 16'h0, 32'h0000_3000);
        wait_for_ack();
        
        // Now we're waiting for read data, o_valid should be low
        check_valid(0, "valid_suppressed_waiting_rdata");
        
        // Provide read data
        @(negedge i_clk);
        i_rdata = 128'hA5A5_A5A5_5A5A_5A5A_A5A5_A5A5_5A5A_5A5A;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata_valid = 0;
        
        // After read completes, o_valid should be low (no pending requests)
        check_valid(0, "valid_after_read_complete");
        
        // Test 4: valid_with_buffered after read - buffer should have the second write
        // The second write from test 2 should still be in buffer
        check_valid(1, "valid_with_buffered_after_read");
        
        // Drain the buffer
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
        
        // Now buffer should be empty, o_valid should be low
        check_valid(0, "valid_empty_buffer");
        
        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Monitor for unexpected failures
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
    reg __req_done = 1'b0;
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // Test task: perform a read operation and check data forwarding
    task automatic do_read(
        input [31:0] addr,
        input [127:0] expected_rdata,
        input string test_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_wdata = 128'h0;
        i_be = 16'hFFFF;
        i_accepted = 0;
        i_rdata_valid = 0;
        i_rdata = 128'h0;
        
        // Wait for request to be accepted
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 1;
        
        // Wait for valid signal
        @(negedge i_clk);
        i_accepted = 0;
        
        // Wait for o_valid to be asserted
        wait(o_valid === 1);
        
        // Provide read data
        @(negedge i_clk);
        i_rdata = expected_rdata;
        i_rdata_valid = 1;
        
        // Check data forwarding
        @(negedge i_clk);
        if (o_rdata !== expected_rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata = %h, expected %h", 
                   test_name, o_rdata, expected_rdata); end
        end
        
        // Check acknowledgment
        if (o_ack !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", test_name); end
        end
        
        // Clear read data valid
        i_rdata_valid = 0;
        i_rdata = 128'h0;
        
        // Wait for ack to deassert
        @(negedge i_clk);
        if (o_ack !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not deasserted", test_name); end
        end
    endtask
    
    // Test valid zero read data
    task automatic test_valid_zero_read_data();
        $display("Testing valid_zero_read_data...");
        do_read(32'h0000_1000, 128'h0000_0000_0000_0000_0000_0000_0000_0000, "valid_zero_read_data");
    endtask
    
    // Test valid nonzero read data
    task automatic test_valid_nonzero_read_data();
        logic [127:0] test_data;
        test_data = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
        $display("Testing valid_nonzero_read_data...");
        do_read(32'h0000_2000, test_data, "valid_nonzero_read_data");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;
        
        // Wait for reset/initialization
        repeat (3) @(negedge i_clk);
        
        // Run tests
        test_valid_zero_read_data();
        test_valid_nonzero_read_data();
        
        // All tests passed
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BUSY_READING_STATE =====
module tb_REQ_BUSY_READING_STATE;
    reg __req_done = 1'b0;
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

    // Test state tracking
    logic [127:0] expected_rdata;
    logic [31:0] test_addr;
    logic [127:0] test_wdata;
    logic [15:0] test_be;

    // Task to apply reset (initialize state)
    task reset_dut();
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
        end
    endtask

    // Task to issue a read request
    task issue_read(input [31:0] addr);
        begin
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 0;
            i_addr = addr;
            i_accepted = 1; // Accept immediately
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
        end
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_rdata = data;
            i_rdata_valid = 1;
            @(posedge i_clk);
            #1;
            i_rdata_valid = 0;
            i_rdata = 0;
        end
    endtask

    // Test 1: busy_reading_set - verify o_valid high and o_write low during read
    task test_busy_reading_set();
        begin
            $display("  [TEST] busy_reading_set");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_1000;
            issue_read(test_addr);
            
            // Check that o_valid is high and o_write is low (read transaction active)
            #1;
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high during read transaction"); end
            end
            if (o_write !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low during read transaction"); end
            end
            if (o_addr !== test_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_addr mismatch during read transaction"); end
            end
            
            // Complete the read
            expected_rdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
            provide_read_data(expected_rdata);
            
            // Check o_rdata
            #1;
            if (o_rdata !== expected_rdata) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read completion"); end
            end
        end
    endtask

    // Test 2: busy_reading_clear - verify o_valid goes low after read data valid
    task test_busy_reading_clear();
        begin
            $display("  [TEST] busy_reading_clear");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_2000;
            issue_read(test_addr);
            
            // Verify read is active
            #1;
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high before read data"); end
            end
            
            // Provide read data
            expected_rdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
            provide_read_data(expected_rdata);
            
            // Check that o_valid goes low after read data valid
            #1;
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read data valid"); end
            end
            if (o_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read completion"); end
            end
            
            // Check o_rdata
            if (o_rdata !== expected_rdata) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read completion"); end
            end
        end
    endtask

    // Test 3: Verify read transaction with delayed acceptance
    task test_read_delayed_acceptance();
        begin
            $display("  [TEST] read_delayed_acceptance");
            reset_dut();
            
            // Issue read request without immediate acceptance
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_3000;
            i_accepted = 0;
            @(posedge i_clk);
            #1;
            // Now accept
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
            
            // Check read is active
            #1;
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after delayed acceptance"); end
            end
            
            // Complete read
            expected_rdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
            provide_read_data(expected_rdata);
            
            #1;
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion (delayed)"); end
            end
            if (o_rdata !== expected_rdata) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch (delayed acceptance)"); end
            end
        end
    endtask

    // Test 4: Verify read transaction with multiple cycles before data valid
    task test_read_multiple_cycles();
        begin
            $display("  [TEST] read_multiple_cycles");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_4000;
            issue_read(test_addr);
            
            // Check read is active
            #1;
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high during multi-cycle read"); end
            end
            
            // Wait a few cycles before providing data
            repeat(3) @(posedge i_clk);
            #1;
            
            // Verify still in read state
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid dropped before data valid"); end
            end
            
            // Provide read data
            expected_rdata = 128'hFFFF_EEEE_DDDD_CCCC_BBBB_AAAA_9999_8888;
            provide_read_data(expected_rdata);
            
            #1;
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after multi-cycle read"); end
            end
            if (o_rdata !== expected_rdata) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch (multi-cycle)"); end
            end
        end
    endtask

    // Test 5: Verify read state is not affected by write requests
    task test_read_not_affected_by_write();
        begin
            $display("  [TEST] read_not_affected_by_write");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_5000;
            issue_read(test_addr);
            
            // Check read is active
            #1;
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high during read"); end
            end
            
            // Try to issue a write while reading
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_6000;
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
            
            // Read should still be active
            #1;
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after write attempt during read"); end
            end
            if (o_write !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low during read after write attempt"); end
            end
            
            // Complete the read
            expected_rdata = 128'h0000_1111_2222_3333_4444_5555_6666_7777;
            provide_read_data(expected_rdata);
            
            #1;
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion (write interference)"); end
            end
            if (o_rdata !== expected_rdata) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch (write interference)"); end
            end
        end
    endtask

    // Main test flow
    initial begin
        $display("Starting REQ_BUSY_READING_STATE tests");
        
        test_busy_reading_set();
        test_busy_reading_clear();
        test_read_delayed_acceptance();
        test_read_multiple_cycles();
        test_read_not_affected_by_write();
        
        $display("PASS: [REQ_BUSY_READING_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WAIT_RDATA_VALID_STATE =====
module tb_REQ_WAIT_RDATA_VALID_STATE;
    reg __req_done = 1'b0;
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

    // Test control
    initial begin
        // Reset state
        @(posedge i_clk);
        #1;
        
        // Test 1: wait_rdata_set - Read request accepted, wait for data
        $display("Test: wait_rdata_set");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_1000;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        // Check that read request is forwarded and accepted
        if (o_valid !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read request not valid after acceptance"); end
        if (o_write !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read request not marked as read"); end
        if (o_addr !== 32'h0000_1000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read address mismatch"); end
        
        // Deassert request and acceptance
        i_req = 0;
        i_accepted = 0;
        
        // Wait a few cycles to ensure state is stable
        repeat (2) @(posedge i_clk);
        #1;
        
        // Check that module is waiting for read data (no new request accepted)
        i_req = 1;
        i_write = 1;  // Try a write request while waiting for read data
        i_addr = 32'h0000_2000;
        i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        i_be = 16'hFFFF;
        @(posedge i_clk);
        #1;
        
        // The write should not be accepted while waiting for read data
        if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] New request accepted while waiting for read data"); end
        
        // Test 2: wait_rdata_clear - Read data arrives, clear wait state
        $display("Test: wait_rdata_clear");
        i_req = 0;
        i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        // Check that read data is output and acknowledged
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read data mismatch"); end
        if (o_ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read not acknowledged"); end
        
        // Deassert read data valid
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Now a new request should be accepted
        i_req = 1;
        i_write = 1;
        i_addr = 32'h0000_3000;
        i_wdata = 128'h0000_0000_0000_0000_0000_0000_0000_0001;
        i_be = 16'h0001;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        // Check that write request is now accepted
        if (o_valid !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] New request not accepted after read data received"); end
        if (o_write !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write request not marked as write"); end
        if (o_addr !== 32'h0000_3000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write address mismatch"); end
        
        // Cleanup
        i_req = 0;
        i_accepted = 0;
        
        // Wait for any pending operations to complete
        repeat (3) @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Monitor for unexpected failures
    always @(posedge i_clk) begin
        // Add any additional monitoring if needed
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_WRITE_REQUEST_BUFFERING u_REQ_WRITE_REQUEST_BUFFERING();
    tb_REQ_BUFFER_POP_FORWARDING u_REQ_BUFFER_POP_FORWARDING();
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_ACK_OWED_MANAGEMENT u_REQ_ACK_OWED_MANAGEMENT();
    tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT();
    tb_REQ_ACKNOWLEDGMENT_GENERATION u_REQ_ACKNOWLEDGMENT_GENERATION();
    tb_REQ_VALID_OUTPUT_CONTROL u_REQ_VALID_OUTPUT_CONTROL();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();
    tb_REQ_WAIT_RDATA_VALID_STATE u_REQ_WAIT_RDATA_VALID_STATE();

    initial begin
        wait (u_REQ_WRITE_REQUEST_BUFFERING.__req_done && u_REQ_BUFFER_POP_FORWARDING.__req_done && u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_ACK_OWED_MANAGEMENT.__req_done && u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.__req_done && u_REQ_ACKNOWLEDGMENT_GENERATION.__req_done && u_REQ_VALID_OUTPUT_CONTROL.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done && u_REQ_WAIT_RDATA_VALID_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

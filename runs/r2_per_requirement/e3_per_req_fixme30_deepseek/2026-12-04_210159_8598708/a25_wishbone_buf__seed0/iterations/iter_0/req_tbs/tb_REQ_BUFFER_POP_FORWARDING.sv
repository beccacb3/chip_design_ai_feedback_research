module tb_REQ_BUFFER_POP_FORWARDING;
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
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected %h, got %h", exp_wdata, o_wdata);
        end
        if (o_be !== exp_be) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected %h, got %h", exp_be, o_be);
        end
        if (o_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch. Expected %h, got %h", exp_addr, o_addr);
        end
        if (o_write !== exp_write) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch. Expected %b, got %b", exp_write, o_write);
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
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be high after buffering write request");
        end
        check_outputs(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_1000, 1'b1);
        
        // Accept the request on the bus
        accept_bus_request();
        
        // Check that o_ack is asserted
        #1;
        if (!o_ack) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_ack should be high after accepting buffered request");
        end
        
        // After acceptance, the buffer should be empty
        // Check that o_valid goes low (no more buffered requests)
        @(negedge i_clk);
        #1;
        if (o_valid) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping the only buffered request");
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
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be high with buffered requests");
        end
        check_outputs(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000, 1'b1);
        
        // Accept first request
        accept_bus_request();
        
        // After acceptance, second request should be forwarded
        #1;
        if (!o_valid) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should remain high with second buffered request");
        end
        check_outputs(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hF0F0, 32'h0000_3000, 1'b1);
        
        // Accept second request
        accept_bus_request();
        
        // Buffer should now be empty
        @(negedge i_clk);
        #1;
        if (o_valid) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping all buffered requests");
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
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping write request");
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
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be low after popping all requests");
        end
        
        test_count++;
        $display("Test 5 (multiple pops) passed");
    end

    // Final check
    initial begin
        // Wait for all tests to complete
        #100;
        if (test_count < 5) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Not all tests completed. Expected 5, got %0d", test_count);
        end
        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Simulation timeout");
    end

endmodule

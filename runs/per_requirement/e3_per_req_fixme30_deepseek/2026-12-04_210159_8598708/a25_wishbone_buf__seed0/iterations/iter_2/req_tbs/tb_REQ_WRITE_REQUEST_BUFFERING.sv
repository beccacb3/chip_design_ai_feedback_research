module tb_REQ_WRITE_REQUEST_BUFFERING;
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

    // Task to apply a single-cycle request (pulse for exactly one clock edge)
    task apply_request(input logic write, input logic [127:0] wdata, 
                      input logic [15:0] be, input logic [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = write;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);  // DUT samples on this edge
        @(negedge i_clk);
        i_req = 0;  // Deassert before next posedge
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
    endtask

    // Task to check buffered request at read pointer
    task check_buffered_request(input int idx, input string scenario);
        if (expected_write[idx] !== o_write) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_write mismatch at buffer idx %0d, expected %0b got %0b", 
                   scenario, idx, expected_write[idx], o_write);
        end
        if (expected_wdata[idx] !== o_wdata) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_wdata mismatch at buffer idx %0d", scenario, idx);
        end
        if (expected_addr[idx] !== o_addr) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_addr mismatch at buffer idx %0d", scenario, idx);
        end
        if (expected_be[idx] !== o_be) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: o_be mismatch at buffer idx %0d", scenario, idx);
        end
    endtask

    // Task to check buffer state
    task check_buffer_state(input string scenario);
        if (expected_used !== dut.wbuf_used_r) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: wbuf_used_r mismatch, expected %0d got %0d", 
                   scenario, expected_used, dut.wbuf_used_r);
        end
        if (expected_wp !== dut.wbuf_wp_r) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: wbuf_wp_r mismatch, expected %0d got %0d", 
                   scenario, expected_wp, dut.wbuf_wp_r);
        end
        if (expected_rp !== dut.wbuf_rp_r) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] %s: wbuf_rp_r mismatch, expected %0d got %0d", 
                   scenario, expected_rp, dut.wbuf_rp_r);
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
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space: o_valid not asserted");
        end
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space: o_ack should be 0");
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
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot: wp should be 2");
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
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full: buffer should be full");
        end
        check_buffer_state("write_request_buffer_full_3");
        
        // Check that the third request was not buffered
        if (dut.wbuf_wdata_r[0] === 128'h0000_0000_0000_0000_0000_0000_0000_0003) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full: third request should not be buffered");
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
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: o_write should be 0");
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
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_write should be 1");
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Testbench timeout");
    end

endmodule

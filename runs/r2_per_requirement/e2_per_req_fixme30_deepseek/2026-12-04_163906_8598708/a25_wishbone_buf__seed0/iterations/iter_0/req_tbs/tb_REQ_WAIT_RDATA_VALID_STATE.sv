`timescale 1ns/1ps

module tb_REQ_WAIT_RDATA_VALID_STATE;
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

    // Task to apply a read request
    task apply_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(negedge i_clk);
        i_req = 0;
    endtask

    // Task to accept the read request on the bus
    task accept_read_request();
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] data);
        @(negedge i_clk);
        i_rdata = data;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata_valid = 0;
    endtask

    // Task to check wait_rdata_valid state (via o_valid and o_ack behavior)
    // Since wait_rdata_valid_r is internal, we verify through observable behavior:
    // - After read accepted, o_valid should be 0 (not ready for new requests)
    // - After rdata_valid, o_ack should pulse and o_valid should return to 1
    task check_waiting_state(input logic expected_waiting);
        @(posedge i_clk);
        #1;
        if (expected_waiting) begin
            if (o_valid !== 0) begin
                $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid should be 0 while waiting for read data");
            end
        end else begin
            if (o_valid !== 1) begin
                $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid should be 1 when not waiting for read data");
            end
        end
    endtask

    // Test 1: wait_rdata_set - Read request accepted, wait for data
    task test_wait_rdata_set();
        $display("Test: wait_rdata_set");
        // Initialize
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        
        // Apply read request
        apply_read_request(32'h0000_1000);
        
        // Accept the request
        accept_read_request();
        
        // Check that we're waiting for read data
        check_waiting_state(1);
        
        // Provide read data
        provide_read_data(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF);
        
        // Check that we're no longer waiting
        check_waiting_state(0);
        
        // Check acknowledgment
        @(posedge i_clk);
        #1;
        if (o_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack should be 1 after read data valid");
        end
        
        // Check read data
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata mismatch");
        end
        
        test_count++;
    endtask

    // Test 2: wait_rdata_clear - After data valid, can accept new requests
    task test_wait_rdata_clear();
        $display("Test: wait_rdata_clear");
        // After previous test, should be ready for new requests
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        
        // Check ready state
        check_waiting_state(0);
        
        // Apply a new read request to verify we can proceed
        apply_read_request(32'h0000_2000);
        
        // Accept the request
        accept_read_request();
        
        // Check waiting state again
        check_waiting_state(1);
        
        // Provide data
        provide_read_data(128'h1111_2222_3333_4444_5555_6666_7777_8888);
        
        // Check cleared state
        check_waiting_state(0);
        
        // Check acknowledgment
        @(posedge i_clk);
        #1;
        if (o_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack should be 1 after second read data valid");
        end
        
        // Check read data
        if (o_rdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata mismatch for second read");
        end
        
        test_count++;
    endtask

    // Test 3: Back-to-back reads - wait_rdata set/clear cycles
    task test_back_to_back_reads();
        $display("Test: back_to_back_reads");
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        
        // First read
        apply_read_request(32'h0000_3000);
        accept_read_request();
        check_waiting_state(1);
        provide_read_data(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111);
        check_waiting_state(0);
        
        // Second read immediately
        apply_read_request(32'h0000_4000);
        accept_read_request();
        check_waiting_state(1);
        provide_read_data(128'h2222_3333_4444_5555_6666_7777_8888_9999);
        check_waiting_state(0);
        
        // Verify both acknowledgments
        @(posedge i_clk);
        #1;
        if (o_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack should be 1 after final read");
        end
        
        test_count++;
    endtask

    // Test 4: Read request not accepted - wait_rdata should not be set
    task test_read_not_accepted();
        $display("Test: read_not_accepted");
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        
        // Apply read request but don't accept
        apply_read_request(32'h0000_5000);
        
        // Should not be waiting for data
        check_waiting_state(0);
        
        // Now accept
        accept_read_request();
        check_waiting_state(1);
        
        // Provide data
        provide_read_data(128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789);
        check_waiting_state(0);
        
        test_count++;
    endtask

    // Test 5: Write request should not affect wait_rdata state
    task test_write_no_effect();
        $display("Test: write_no_effect");
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        
        // Apply write request
        @(negedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_6000;
        @(negedge i_clk);
        i_req = 0;
        
        // Should not be waiting for read data
        check_waiting_state(0);
        
        // Accept the write
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
        
        // Still not waiting for read data
        check_waiting_state(0);
        
        test_count++;
    endtask

    // Main test sequence
    initial begin
        // Reset state
        @(negedge i_clk);
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        
        // Wait for reset
        repeat (2) @(negedge i_clk);
        
        // Run tests
        test_wait_rdata_set();
        test_wait_rdata_clear();
        test_back_to_back_reads();
        test_read_not_accepted();
        test_write_no_effect();
        
        // All tests passed
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Simulation timeout");
    end

endmodule

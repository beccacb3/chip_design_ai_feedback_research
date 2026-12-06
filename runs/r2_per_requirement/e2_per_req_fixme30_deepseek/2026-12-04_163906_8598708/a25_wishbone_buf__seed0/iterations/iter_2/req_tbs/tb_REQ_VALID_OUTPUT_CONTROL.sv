module tb_REQ_VALID_OUTPUT_CONTROL;
    // DUT interface signals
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

    // Testbench local variables
    logic [127:0] test_data;
    logic [15:0] test_be;
    logic [31:0] test_addr;

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task to apply a write request
    task apply_write_request(input [127:0] data, input [15:0] be, input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = data;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    endtask

    // Task to apply a read request
    task apply_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    endtask

    // Task to accept a request (simulate bus acceptance)
    task accept_request();
        @(negedge i_clk);
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] data);
        @(negedge i_clk);
        i_rdata = data;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        i_rdata_valid = 0;
    endtask

    // Task to check o_valid with expected value
    task check_valid(input logic expected, input string scenario);
        #1;
        if (o_valid !== expected) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] %s: o_valid = %b, expected %b", scenario, o_valid, expected);
        end
    endtask

    // Task to wait for a few clock cycles
    task wait_cycles(input int cycles);
        repeat (cycles) @(posedge i_clk);
        #1;
    endtask

    // Test 1: valid_with_buffered - buffer a write request, then check o_valid
    task test_valid_with_buffered();
        $display("  Running test: valid_with_buffered");
        // Reset state by waiting
        wait_cycles(2);
        
        // Buffer a write request (push into buffer)
        test_data = 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344;
        test_be = 16'hF0F0;
        test_addr = 32'h0000_1000;
        apply_write_request(test_data, test_be, test_addr);
        
        // Check o_valid is asserted (new request or buffered)
        check_valid(1, "valid_with_buffered - after write request");
        
        // Accept the request to move it to buffer
        accept_request();
        
        // After acceptance, buffer may be empty, so o_valid may be 0
        // Check that o_valid is either 0 (buffer empty) or 1 (if still buffered)
        // For single request, it should be 0 after acceptance
        check_valid(0, "valid_with_buffered - after acceptance (buffer empty)");
        
        // Wait for pop to occur (should happen after acceptance)
        wait_cycles(2);
        
        // Check o_valid still 0 (no more requests)
        check_valid(0, "valid_with_buffered - during processing");
        
        // Complete the write by accepting the popped request
        accept_request();
        wait_cycles(2);
        
        // Check o_valid deasserted (no more requests)
        check_valid(0, "valid_with_buffered - after completion");
    endtask

    // Test 2: valid_with_new_request - new request directly drives o_valid
    task test_valid_with_new_request();
        $display("  Running test: valid_with_new_request");
        // Ensure buffer is empty
        wait_cycles(2);
        
        // Apply a new write request
        test_data = 128'hA5A5_A5A5_5A5A_5A5A_1234_5678_9ABC_DEF0;
        test_be = 16'h00FF;
        test_addr = 32'h0000_2000;
        apply_write_request(test_data, test_be, test_addr);
        
        // Check o_valid asserted for new request
        check_valid(1, "valid_with_new_request - new write");
        
        // Accept and complete
        accept_request();
        wait_cycles(2);
        accept_request();
        wait_cycles(2);
        
        // Apply a new read request
        apply_read_request(32'h0000_3000);
        
        // Check o_valid asserted for new read request
        check_valid(1, "valid_with_new_request - new read");
        
        // Accept the read request
        accept_request();
        
        // Check o_valid still asserted while waiting for read data
        // Note: spec says o_valid is suppressed while waiting for read data
        check_valid(0, "valid_with_new_request - read accepted (waiting for data)");
        
        // Provide read data
        provide_read_data(128'h1111_2222_3333_4444_5555_6666_7777_8888);
        
        // Check o_valid deasserted after read completes
        check_valid(0, "valid_with_new_request - read complete");
    endtask

    // Test 3: valid_suppressed_waiting_rdata - o_valid suppressed while waiting for read data
    task test_valid_suppressed_waiting_rdata();
        $display("  Running test: valid_suppressed_waiting_rdata");
        // Ensure clean state
        wait_cycles(2);
        
        // Start a read request
        apply_read_request(32'h0000_4000);
        
        // Accept the read request
        accept_request();
        
        // Check o_valid is suppressed while waiting for read data
        check_valid(0, "valid_suppressed_waiting_rdata - waiting for data");
        
        // Provide read data
        provide_read_data(128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000);
        
        // Check o_valid deasserted after read completes
        check_valid(0, "valid_suppressed_waiting_rdata - after read");
        
        // Now test with buffered write while waiting for read
        // Start another read
        apply_read_request(32'h0000_5000);
        accept_request();
        
        // While waiting for read data, buffer a write request
        test_data = 128'h0102_0304_0506_0708_090A_0B0C_0D0E_0F10;
        test_be = 16'hFFFF;
        test_addr = 32'h0000_6000;
        apply_write_request(test_data, test_be, test_addr);
        
        // o_valid should still be suppressed because we're waiting for read data
        check_valid(0, "valid_suppressed_waiting_rdata - buffered write while reading");
        
        // Complete the read
        provide_read_data(128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210);
        
        // Wait for DUT to settle and present the buffered write
        wait_cycles(1);
        
        // Now o_valid should be asserted for the buffered write
        check_valid(1, "valid_suppressed_waiting_rdata - after read, buffered write");
        
        // Complete the buffered write
        accept_request();
        wait_cycles(2);
        accept_request();
        wait_cycles(2);
        
        // Check o_valid deasserted
        check_valid(0, "valid_suppressed_waiting_rdata - all complete");
    endtask

    // Test 4: valid_with_multiple_buffered - verify o_valid stays high with multiple buffered requests
    task test_valid_with_multiple_buffered();
        $display("  Running test: valid_with_multiple_buffered");
        // Ensure clean state
        wait_cycles(2);
        
        // Buffer two write requests
        test_data = 128'h1111_1111_2222_2222_3333_3333_4444_4444;
        test_be = 16'hAAAA;
        test_addr = 32'h0000_7000;
        apply_write_request(test_data, test_be, test_addr);
        
        test_data = 128'h5555_5555_6666_6666_7777_7777_8888_8888;
        test_be = 16'h5555;
        test_addr = 32'h0000_8000;
        apply_write_request(test_data, test_be, test_addr);
        
        // Check o_valid is asserted (buffered requests)
        check_valid(1, "valid_with_multiple_buffered - two requests buffered");
        
        // Accept first request
        accept_request();
        
        // o_valid should still be asserted because second request is buffered
        check_valid(1, "valid_with_multiple_buffered - after first acceptance");
        
        // Accept second request
        accept_request();
        wait_cycles(2);
        
        // Check o_valid deasserted (buffer empty)
        check_valid(0, "valid_with_multiple_buffered - after all accepted");
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_VALID_OUTPUT_CONTROL tests");
        
        // Wait for initial reset/clear
        wait_cycles(3);
        
        // Run all tests
        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();
        test_valid_with_multiple_buffered();
        
        // All tests passed
        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] Testbench timeout");
    end

endmodule

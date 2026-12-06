`timescale 1ns/1ps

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

    // Test control
    int test_num = 0;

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

    // Task to accept a request from bus
    task accept_bus_request();
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_accepted = 0;
    endtask

    // Task to provide read data
    task provide_read_data(input logic [127:0] rdata);
        @(negedge i_clk);
        i_rdata = rdata;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata_valid = 0;
    endtask

    // Test 1: write_request_with_buffer_space
    task test_write_request_with_buffer_space();
        logic [127:0] test_data = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        logic [15:0] test_be = 16'hF0F0;
        logic [31:0] test_addr = 32'h0000_1000;
        
        $display("Test 1: write_request_with_buffer_space");
        apply_request(1, test_data, test_be, test_addr);
        
        // Check that request is buffered and output matches
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted after write request");
        if (o_write !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write not correct for write request");
        if (o_wdata !== test_data) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch");
        if (o_be !== test_be) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch");
        if (o_addr !== test_addr) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch");
        
        // Accept the request
        accept_bus_request();
        
        // Check acknowledgment
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not asserted after acceptance");
        
        // Clear ack
        @(negedge i_clk);
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not cleared");
    endtask

    // Test 2: write_request_buffer_one_slot
    task test_write_request_buffer_one_slot();
        logic [127:0] data1 = 128'h1111_1111_1111_1111_1111_1111_1111_1111;
        logic [127:0] data2 = 128'h2222_2222_2222_2222_2222_2222_2222_2222;
        logic [15:0] be1 = 16'hAAAA;
        logic [15:0] be2 = 16'h5555;
        logic [31:0] addr1 = 32'h0000_2000;
        logic [31:0] addr2 = 32'h0000_3000;
        
        $display("Test 2: write_request_buffer_one_slot");
        // First request
        apply_request(1, data1, be1, addr1);
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First request not valid");
        
        // Second request while first is pending
        apply_request(1, data2, be2, addr2);
        
        // Check that second request is buffered
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second request not valid");
        if (o_wdata !== data1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First data not still output");
        
        // Accept first request
        accept_bus_request();
        
        // Check that second request is now output
        @(negedge i_clk);
        if (o_wdata !== data2) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second data not output after first accepted");
        if (o_be !== be2) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second byte enable mismatch");
        if (o_addr !== addr2) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second address mismatch");
        
        // Accept second request
        accept_bus_request();
        @(negedge i_clk);
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not cleared after second accept");
    endtask

    // Test 3: write_request_buffer_full
    task test_write_request_buffer_full();
        logic [127:0] data1 = 128'h3333_3333_3333_3333_3333_3333_3333_3333;
        logic [127:0] data2 = 128'h4444_4444_4444_4444_4444_4444_4444_4444;
        logic [127:0] data3 = 128'h5555_5555_5555_5555_5555_5555_5555_5555;
        logic [15:0] be = 16'hFFFF;
        logic [31:0] addr1 = 32'h0000_4000;
        logic [31:0] addr2 = 32'h0000_5000;
        logic [31:0] addr3 = 32'h0000_6000;
        
        $display("Test 3: write_request_buffer_full");
        // Fill buffer with two requests
        apply_request(1, data1, be, addr1);
        apply_request(1, data2, be, addr2);
        
        // Third request should not be accepted (buffer full)
        apply_request(1, data3, be, addr3);
        
        // Check that third request is not output
        if (o_wdata === data3) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third request incorrectly output when buffer full");
        
        // Accept first request
        accept_bus_request();
        
        // Now third request should be buffered
        @(negedge i_clk);
        apply_request(1, data3, be, addr3);
        
        // Check third request is now output after first accepted
        if (o_wdata !== data2) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second request not output after first accepted");
        
        // Accept second request
        accept_bus_request();
        
        // Check third request is now output
        @(negedge i_clk);
        if (o_wdata !== data3) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third request not output after second accepted");
        if (o_addr !== addr3) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third address mismatch");
        
        // Accept third request
        accept_bus_request();
        @(negedge i_clk);
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not cleared after third accept");
    endtask

    // Test 4: buffered_read_request
    task test_buffered_read_request();
        logic [127:0] read_data = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        logic [31:0] read_addr = 32'h0000_7000;
        
        $display("Test 4: buffered_read_request");
        // Issue read request
        apply_request(0, 0, 0, read_addr);
        
        // Check read request is output
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read request not valid");
        if (o_write !== 0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read request not marked as read");
        if (o_addr !== read_addr) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read address mismatch");
        
        // Accept read request
        accept_bus_request();
        
        // Provide read data
        provide_read_data(read_data);
        
        // Check read data output
        @(negedge i_clk);
        if (o_rdata !== read_data) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read data mismatch");
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read acknowledgment not asserted");
        
        // Clear ack
        @(negedge i_clk);
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read ack not cleared");
    endtask

    // Test 5: buffered_write_request
    task test_buffered_write_request();
        logic [127:0] write_data = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
        logic [15:0] write_be = 16'h0F0F;
        logic [31:0] write_addr = 32'h0000_8000;
        
        $display("Test 5: buffered_write_request");
        // Issue write request
        apply_request(1, write_data, write_be, write_addr);
        
        // Check write request is output
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not valid");
        if (o_write !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not marked as write");
        if (o_wdata !== write_data) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write data mismatch");
        if (o_be !== write_be) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write byte enable mismatch");
        if (o_addr !== write_addr) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write address mismatch");
        
        // Accept write request
        accept_bus_request();
        
        // Check acknowledgment
        @(negedge i_clk);
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write acknowledgment not asserted");
        
        // Clear ack
        @(negedge i_clk);
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write ack not cleared");
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        
        // Wait for reset/initialization
        repeat (2) @(negedge i_clk);
        
        // Run tests
        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();
        
        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test timeout");
    end

endmodule

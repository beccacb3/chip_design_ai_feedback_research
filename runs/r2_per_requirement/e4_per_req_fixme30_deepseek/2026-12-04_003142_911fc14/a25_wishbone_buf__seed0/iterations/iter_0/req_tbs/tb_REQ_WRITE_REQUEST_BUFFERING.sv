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
    initial begin
        // Initialize inputs
        @(posedge i_clk);
        #1;
        
        // Test 1: write_request_with_buffer_space
        $display("Test: write_request_with_buffer_space");
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_1000;
        @(posedge i_clk);
        #1;
        // Check that request is buffered (o_valid should be 1, o_ack should be 1 for direct acceptance)
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted for write request with buffer space");
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not asserted for write request with buffer space");
        if (o_write !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write not correct for write request");
        if (o_wdata !== i_wdata) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch");
        if (o_be !== i_be) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch");
        if (o_addr !== i_addr) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch");
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 2: write_request_buffer_one_slot
        $display("Test: write_request_buffer_one_slot");
        // First request - should be accepted directly
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h00FF;
        i_addr = 32'h0000_2000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write not acknowledged");
        
        // Second request - should be buffered (no ack yet)
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'hFF00;
        i_addr = 32'h0000_3000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should not be acknowledged (buffered)");
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted for buffered write");
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 3: write_request_buffer_full
        $display("Test: write_request_buffer_full");
        // Fill buffer with two requests
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_4000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write to fill buffer not acknowledged");
        
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
        i_be = 16'hF0F0;
        i_addr = 32'h0000_5000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should be buffered");
        
        // Third request - buffer should be full
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h0101_0202_0303_0404_0505_0606_0707_0808;
        i_be = 16'h00FF;
        i_addr = 32'h0000_6000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third write should not be acknowledged (buffer full)");
        if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid should be 0 when buffer is full");
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 4: buffered_read_request
        $display("Test: buffered_read_request");
        // First, drain the write buffer by accepting requests
        // Accept first buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Accept second buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Now test read request buffering
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_7000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read request not acknowledged");
        if (o_write !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write should be 0 for read");
        if (o_addr !== i_addr) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read address mismatch");
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 5: buffered_write_request
        $display("Test: buffered_write_request");
        // Send a write request that will be buffered
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_8000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not acknowledged");
        
        // Send another write that will be buffered
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1357_9BDF_2468_ACE0_1357_9BDF_2468_ACE0;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_9000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should be buffered");
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Drain buffer and verify buffered data
        // Accept first buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        // Check first buffered write data
        if (o_wdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First buffered write data mismatch");
        if (o_addr !== 32'h0000_8000) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First buffered write address mismatch");
        if (o_be !== 16'hFFFF) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First buffered write byte enable mismatch");
        
        // Accept second buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        // Check second buffered write data
        if (o_wdata !== 128'h1357_9BDF_2468_ACE0_1357_9BDF_2468_ACE0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second buffered write data mismatch");
        if (o_addr !== 32'h0000_9000) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second buffered write address mismatch");
        if (o_be !== 16'h0F0F) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second buffered write byte enable mismatch");
        
        // Final drain
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

endmodule

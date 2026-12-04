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
    initial begin
        // Initialize inputs
        @(posedge i_clk);
        #1;
        
        // Test 1: wait_rdata_set - Read request accepted, wait for data
        $display("Test: wait_rdata_set");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h1000;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        // Check that o_valid is set and o_ack is not yet asserted
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set after read request accepted");
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack should not be set while waiting for read data");
        
        // Deassert request and accepted
        i_req = 0;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Verify still waiting for read data
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid cleared prematurely while waiting for read data");
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack asserted before read data valid");
        
        // Test 2: wait_rdata_clear - Read data becomes valid
        $display("Test: wait_rdata_clear");
        i_rdata = 128'hDEADBEEF;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is asserted and o_valid is cleared
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted when read data valid");
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not cleared after read data valid");
        if (o_rdata !== 128'hDEADBEEF) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect");
        
        // Deassert read data valid
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Verify state cleared
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not cleared after read completion");
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not cleared after read completion");
        
        // Test 3: Back-to-back read requests
        $display("Test: back-to-back reads");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h2000;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set for second read");
        
        // Complete first read
        i_rdata = 128'hCAFEBABE;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted for second read completion");
        if (o_rdata !== 128'hCAFEBABE) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect for second read");
        
        // Cleanup
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Test 4: Read request not accepted (i_accepted low)
        $display("Test: read not accepted");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h3000;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Should not set wait state if not accepted
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid set when read not accepted");
        
        // Now accept the read
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set when read accepted");
        
        // Complete the read
        i_rdata = 128'h12345678;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted for delayed read");
        if (o_rdata !== 128'h12345678) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect for delayed read");
        
        // Cleanup
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Test 5: Read data valid without request
        $display("Test: read data valid without request");
        i_rdata_valid = 1;
        i_rdata = 128'hFFFFFFFF;
        @(posedge i_clk);
        #1;
        
        // Should not affect state
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack asserted without read request");
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid set without read request");
        
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

    // Monitor for unexpected behavior
    always @(posedge i_clk) begin
        // Add any additional monitoring if needed
    end

endmodule

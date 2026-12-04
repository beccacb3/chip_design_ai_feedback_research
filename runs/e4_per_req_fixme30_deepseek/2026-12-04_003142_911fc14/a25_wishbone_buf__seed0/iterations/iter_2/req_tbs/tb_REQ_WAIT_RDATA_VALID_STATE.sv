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

    // Task to wait for next clock edge and settle
    task wait_clk_settle;
        @(posedge i_clk);
        #1;
    endtask

    // Task to issue a read request and wait for acceptance
    // Holds i_req and i_accepted for two clock edges to ensure
    // the DUT registers the acceptance and sets o_valid
    task issue_read(input [31:0] addr);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 1;
        wait_clk_settle();  // Edge 1: acceptance sampled
        wait_clk_settle();  // Edge 2: o_valid should be set
        i_req = 0;
        i_accepted = 0;
        wait_clk_settle();  // Edge 3: settle after deassert
    endtask

    // Task to complete a read with data
    task complete_read(input [127:0] data);
        i_rdata = data;
        i_rdata_valid = 1;
        wait_clk_settle();  // Edge: data valid sampled
        i_rdata_valid = 0;
        wait_clk_settle();  // Edge: settle after deassert
    endtask

    // Test control
    initial begin
        // Initialize inputs
        wait_clk_settle();
        
        // Test 1: wait_rdata_set - Read request accepted, wait for data
        $display("Test: wait_rdata_set");
        issue_read(32'h1000);
        
        // Check that o_valid is set and o_ack is not yet asserted
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set after read request accepted");
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack should not be set while waiting for read data");
        
        // Verify still waiting for read data
        wait_clk_settle();
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid cleared prematurely while waiting for read data");
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack asserted before read data valid");
        
        // Test 2: wait_rdata_clear - Read data becomes valid
        $display("Test: wait_rdata_clear");
        complete_read(128'hDEADBEEF);
        
        // Check that o_ack is asserted and o_valid is cleared
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted when read data valid");
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not cleared after read data valid");
        if (o_rdata !== 128'hDEADBEEF) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect");
        
        // Verify state cleared
        wait_clk_settle();
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not cleared after read completion");
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not cleared after read completion");
        
        // Test 3: Back-to-back read requests
        $display("Test: back-to-back reads");
        issue_read(32'h2000);
        
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set for second read");
        
        // Complete first read
        complete_read(128'hCAFEBABE);
        
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted for second read completion");
        if (o_rdata !== 128'hCAFEBABE) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect for second read");
        
        // Cleanup
        wait_clk_settle();
        
        // Test 4: Read request not accepted (i_accepted low)
        $display("Test: read not accepted");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h3000;
        i_accepted = 0;
        wait_clk_settle();
        
        // Should not set wait state if not accepted
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid set when read not accepted");
        
        // Now accept the read - hold for two edges
        i_accepted = 1;
        wait_clk_settle();  // Edge 1: acceptance sampled
        wait_clk_settle();  // Edge 2: o_valid should be set
        i_req = 0;
        i_accepted = 0;
        wait_clk_settle();
        
        if (o_valid !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set when read accepted");
        
        // Complete the read
        complete_read(128'h12345678);
        
        if (o_ack !== 1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted for delayed read");
        if (o_rdata !== 128'h12345678) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect for delayed read");
        
        // Cleanup
        wait_clk_settle();
        
        // Test 5: Read data valid without request
        $display("Test: read data valid without request");
        i_rdata_valid = 1;
        i_rdata = 128'hFFFFFFFF;
        wait_clk_settle();
        
        // Should not affect state
        if (o_ack !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack asserted without read request");
        if (o_valid !== 0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid set without read request");
        
        i_rdata_valid = 0;
        wait_clk_settle();
        
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

endmodule

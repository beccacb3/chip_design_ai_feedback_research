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
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read request not valid after acceptance");
        if (o_write !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read request not marked as read");
        if (o_addr !== 32'h0000_1000) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read address mismatch");
        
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
        if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] New request accepted while waiting for read data");
        
        // Test 2: wait_rdata_clear - Read data arrives, clear wait state
        $display("Test: wait_rdata_clear");
        i_req = 0;
        i_rdata = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        // Check that read data is output and acknowledged
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788) 
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read data mismatch");
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read not acknowledged");
        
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
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] New request not accepted after read data received");
        if (o_write !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write request not marked as write");
        if (o_addr !== 32'h0000_3000) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write address mismatch");
        
        // Cleanup
        i_req = 0;
        i_accepted = 0;
        
        // Wait for any pending operations to complete
        repeat (3) @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

    // Monitor for unexpected failures
    always @(posedge i_clk) begin
        // Add any additional monitoring if needed
    end

endmodule

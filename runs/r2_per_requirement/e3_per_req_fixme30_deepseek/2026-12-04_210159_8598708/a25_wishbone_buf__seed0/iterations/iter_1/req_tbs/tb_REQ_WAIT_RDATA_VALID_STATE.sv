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

    // Task to apply a read request
    task apply_read_request(input [31:0] addr);
        begin
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 0;
            i_addr = addr;
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
        end
    endtask

    // Task to apply a write request
    task apply_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        begin
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 1;
            i_addr = addr;
            i_wdata = wdata;
            i_be = be;
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
        end
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] rdata);
        begin
            @(posedge i_clk);
            #1;
            i_rdata = rdata;
            i_rdata_valid = 1;
            @(posedge i_clk);
            #1;
            i_rdata_valid = 0;
        end
    endtask

    initial begin
        // Test 1: wait_rdata_set - Read request accepted, wait for data
        $display("Test: wait_rdata_set");
        apply_read_request(32'h0000_1000);
        
        // Verify read request was forwarded to bus
        if (o_write !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read request not marked as read");
        if (o_addr !== 32'h0000_1000) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read address mismatch");
        
        // Try a write request while waiting for read data - should NOT be accepted
        apply_write_request(32'h0000_2000, 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hFFFF);
        
        // Verify write was NOT accepted (o_valid should be 0 for the write attempt)
        if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] New request accepted while waiting for read data");
        if (o_write !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write request incorrectly forwarded while waiting for read data");
        
        // Test 2: wait_rdata_clear - Read data arrives, clear wait state
        $display("Test: wait_rdata_clear");
        provide_read_data(128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788);
        
        // Verify read data is output and acknowledged
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788) 
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read data mismatch");
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Read not acknowledged");
        
        // Now a new write request should be accepted
        apply_write_request(32'h0000_3000, 128'h0000_0000_0000_0000_0000_0000_0000_0001, 16'h0001);
        
        // Verify write request is now accepted
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] New request not accepted after read data received");
        if (o_write !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write request not marked as write");
        if (o_addr !== 32'h0000_3000) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write address mismatch");
        if (o_wdata !== 128'h0000_0000_0000_0000_0000_0000_0000_0001) 
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write data mismatch");
        if (o_be !== 16'h0001) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Byte enable mismatch");
        
        // Wait for any pending operations to complete
        repeat (3) @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

endmodule

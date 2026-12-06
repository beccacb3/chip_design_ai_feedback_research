`timescale 1ns/1ps

module tb_REQ_VALID_OUTPUT_CONTROL;

// DUT signals
logic i_clk;
logic i_req;
logic i_write;
logic [127:0] i_wdata;
logic [15:0] i_be;
logic [31:0] i_addr;
logic [127:0] o_rdata;
logic o_ack;
logic o_valid;
logic i_accepted;
logic o_write;
logic [127:0] o_wdata;
logic [15:0] o_be;
logic [31:0] o_addr;
logic [127:0] i_rdata;
logic i_rdata_valid;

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
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

// Testbench control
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
    @(posedge i_clk);
    #1;
    
    // Test 1: valid_with_buffered
    // Push a write request into buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_1000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high with buffered request
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted with buffered request");
    end
    
    // Test 2: valid_with_new_request
    // New request while buffer has space
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
    i_be = 16'h0F0F;
    i_addr = 32'h0000_2000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high with new request
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted with new request");
    end
    
    // Test 3: valid_suppressed_waiting_rdata
    // Issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_3000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high for read request
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted for read request");
    end
    
    // Accept the read request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Now we should be waiting for read data
    // Check o_valid is suppressed while waiting for rdata
    if (o_valid !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data");
    end
    
    // Provide read data
    i_rdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read data valid, o_valid should be high again (if there are buffered requests)
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not re-asserted after read data valid");
    end
    
    // Test 4: valid_suppressed_waiting_rdata with buffered writes
    // Fill buffer with writes
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_4000;
    @(posedge i_clk);
    #1;
    
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h2222_3333_4444_5555_6666_7777_8888_9999;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_5000;
    @(posedge i_clk);
    #1;
    
    // Now issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_6000;
    @(posedge i_clk);
    #1;
    
    // Accept the read
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // While waiting for read data, o_valid should be suppressed
    if (o_valid !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data with buffered writes");
    end
    
    // Complete the read
    i_rdata = 128'h0000_0000_0000_0000_0000_0000_0000_0000;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read completes, o_valid should be high due to buffered writes
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not re-asserted after read data valid with buffered writes");
    end
    
    // Test 5: valid_suppressed_waiting_rdata with no buffered requests
    // Wait for all buffered writes to be processed
    // Process the two buffered writes
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Now issue a read request with no buffered writes
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_7000;
    @(posedge i_clk);
    #1;
    
    // Accept the read
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // While waiting for read data, o_valid should be suppressed
    if (o_valid !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data with no buffered requests");
    end
    
    // Complete the read
    i_rdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read completes, o_valid should be low (no pending requests)
    if (o_valid !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not low after all requests completed");
    end
    
    // Test 6: valid_with_new_request after buffer empty
    // Issue a new write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
    i_be = 16'hAAAA;
    i_addr = 32'h0000_8000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high with new request
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted with new request after buffer empty");
    end
    
    // Test 7: valid_suppressed_waiting_rdata with new request during wait
    // Issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_9000;
    @(posedge i_clk);
    #1;
    
    // Accept the read
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // While waiting for read data, issue a new write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h0101_0202_0303_0404_0505_0606_0707_0808;
    i_be = 16'h00FF;
    i_addr = 32'h0000_A000;
    @(posedge i_clk);
    #1;
    
    // o_valid should still be suppressed while waiting for read data
    if (o_valid !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data with new write request");
    end
    
    // Complete the read
    i_rdata = 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read completes, o_valid should be high due to buffered write
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not re-asserted after read data valid with new write request");
    end
    
    // Clean up
    i_req = 0;
    i_write = 0;
    
    // Wait a few cycles to ensure no unexpected behavior
    repeat (5) @(posedge i_clk);
    #1;
    
    $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
    $finish;
end

endmodule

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

// Task to issue a write request
task issue_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    begin
        @(negedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    end
endtask

// Task to issue a read request
task issue_read(input [31:0] addr);
    begin
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    end
endtask

// Task to accept a request (only when o_valid is high)
task accept_request();
    begin
        // Wait for o_valid to be asserted
        wait (o_valid === 1'b1);
        @(negedge i_clk);
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        // Wait for DUT to update state
        @(negedge i_clk);
    end
endtask

// Task to provide read data
task provide_rdata(input [127:0] rdata);
    begin
        @(negedge i_clk);
        i_rdata = rdata;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        i_rdata_valid = 0;
        // Wait for DUT to update state
        @(negedge i_clk);
    end
endtask

// Task to check o_valid
task check_valid(input logic expected, input string msg);
    begin
        if (o_valid !== expected) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] %s (expected %0d, got %0d)", msg, expected, o_valid);
        end
    end
endtask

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
    
    // Wait for initialization
    @(posedge i_clk);
    #1;
    
    // Test 1: valid_with_buffered
    // Push a write request into buffer
    issue_write(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hFFFF, 32'h0000_1000);
    check_valid(1'b1, "o_valid not asserted with buffered request");
    
    // Test 2: valid_with_new_request
    // New request while buffer has space
    issue_write(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000);
    check_valid(1'b1, "o_valid not asserted with new request");
    
    // Test 3: valid_suppressed_waiting_rdata
    // Issue a read request
    issue_read(32'h0000_3000);
    check_valid(1'b1, "o_valid not asserted for read request");
    
    // Accept the read request
    accept_request();
    
    // Now we should be waiting for read data
    check_valid(1'b0, "o_valid not suppressed while waiting for read data");
    
    // Provide read data
    provide_rdata(128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789);
    
    // After read data valid, o_valid should be high again (buffered writes exist)
    check_valid(1'b1, "o_valid not re-asserted after read data valid");
    
    // Test 4: valid_suppressed_waiting_rdata with buffered writes
    // Fill buffer with writes
    issue_write(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'h0000_4000);
    issue_write(128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'hFFFF, 32'h0000_5000);
    
    // Now issue a read request
    issue_read(32'h0000_6000);
    check_valid(1'b1, "o_valid not asserted for read request with buffered writes");
    
    // Accept the read
    accept_request();
    
    // While waiting for read data, o_valid should be suppressed
    check_valid(1'b0, "o_valid not suppressed while waiting for read data with buffered writes");
    
    // Complete the read
    provide_rdata(128'h0000_0000_0000_0000_0000_0000_0000_0000);
    
    // After read completes, o_valid should be high due to buffered writes
    check_valid(1'b1, "o_valid not re-asserted after read data valid with buffered writes");
    
    // Test 5: valid_suppressed_waiting_rdata with no buffered requests
    // Process the two buffered writes
    accept_request();
    accept_request();
    
    // Now issue a read request with no buffered writes
    issue_read(32'h0000_7000);
    check_valid(1'b1, "o_valid not asserted for read request with no buffered writes");
    
    // Accept the read
    accept_request();
    
    // While waiting for read data, o_valid should be suppressed
    check_valid(1'b0, "o_valid not suppressed while waiting for read data with no buffered requests");
    
    // Complete the read
    provide_rdata(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0);
    
    // After read completes, o_valid should be low (no pending requests)
    check_valid(1'b0, "o_valid not low after all requests completed");
    
    // Test 6: valid_with_new_request after buffer empty
    // Issue a new write request
    issue_write(128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, 16'hAAAA, 32'h0000_8000);
    check_valid(1'b1, "o_valid not asserted with new request after buffer empty");
    
    // Test 7: valid_suppressed_waiting_rdata with new request during wait
    // Issue a read request
    issue_read(32'h0000_9000);
    check_valid(1'b1, "o_valid not asserted for read request before accept");
    
    // Accept the read
    accept_request();
    
    // While waiting for read data, issue a new write request
    issue_write(128'h0101_0202_0303_0404_0505_0606_0707_0808, 16'h00FF, 32'h0000_A000);
    
    // o_valid should still be suppressed while waiting for read data
    check_valid(1'b0, "o_valid not suppressed while waiting for read data with new write request");
    
    // Complete the read
    provide_rdata(128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF);
    
    // After read completes, o_valid should be high due to buffered write
    check_valid(1'b1, "o_valid not re-asserted after read data valid with new write request");
    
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

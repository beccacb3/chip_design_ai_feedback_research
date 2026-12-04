`timescale 1ns/1ps

module tb_REQ_READ_DATA_FORWARDING;

// DUT signals
logic i_clk = 0;
logic i_req = 0;
logic i_write = 0;
logic [127:0] i_wdata = '0;
logic [15:0] i_be = '0;
logic [31:0] i_addr = '0;
logic [127:0] o_rdata;
logic o_ack;
logic o_valid;
logic i_accepted = 0;
logic o_write;
logic [127:0] o_wdata;
logic [15:0] o_be;
logic [31:0] o_addr;
logic [127:0] i_rdata = '0;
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

// Task: perform a read operation and check data forwarding
task do_read(input [127:0] expected_data, input string test_name);
    begin
        // Initialize for read
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_1000;
        i_wdata = '0;
        i_be = '0;
        
        // Wait for request to be presented on outputs
        @(posedge i_clk);
        #1;
        if (!o_valid) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_valid not asserted for read request", test_name);
        end
        if (o_write !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_write not 0 for read request", test_name);
        end
        if (o_addr !== 32'h0000_1000) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_addr mismatch", test_name);
        end
        
        // Accept the request
        @(negedge i_clk);
        i_accepted = 1;
        
        // Wait for acceptance to take effect
        @(posedge i_clk);
        #1;
        
        // Deassert request and acceptance
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        
        // Provide read data
        @(negedge i_clk);
        i_rdata = expected_data;
        i_rdata_valid = 1;
        
        // Check data forwarding and acknowledgment
        @(posedge i_clk);
        #1;
        if (o_rdata !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_rdata mismatch. Expected %h, got %h", 
                   test_name, expected_data, o_rdata);
        end
        if (!o_ack) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_ack not asserted after read data valid", test_name);
        end
        
        // Clear read data valid
        @(negedge i_clk);
        i_rdata_valid = 0;
        i_rdata = '0;
        
        // Wait for ack to deassert
        @(posedge i_clk);
        #1;
        if (o_ack) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_ack not deasserted after read completion", test_name);
        end
    end
endtask

// Main test sequence
initial begin
    // Wait for initialization
    repeat (2) @(posedge i_clk);
    
    // Test 1: Valid zero read data
    do_read(128'h0000_0000_0000_0000_0000_0000_0000_0000, "valid_zero_read_data");
    
    // Test 2: Valid non-zero read data
    do_read(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, "valid_nonzero_read_data");
    
    // All tests passed
    $display("PASS: [REQ_READ_DATA_FORWARDING]");
    $finish;
end

// Timeout watchdog
initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Test timeout");
end

endmodule

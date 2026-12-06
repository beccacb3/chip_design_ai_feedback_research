`timescale 1ns/1ps

module tb_REQ_READ_DATA_FORWARDING;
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
    
    // Test task: perform a read operation and check data forwarding
    task automatic do_read(
        input [31:0] addr,
        input [127:0] expected_rdata,
        input string test_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_wdata = 128'h0;
        i_be = 16'hFFFF;
        i_accepted = 0;
        i_rdata_valid = 0;
        i_rdata = 128'h0;
        
        // Wait for request to be accepted (i_accepted high while i_req is high)
        @(negedge i_clk);
        i_accepted = 1;
        
        // Wait for the DUT to accept the request
        @(negedge i_clk);
        i_accepted = 0;
        i_req = 0;
        
        // Wait a couple of cycles for the DUT to process the read request
        repeat (2) @(negedge i_clk);
        
        // Provide read data
        i_rdata = expected_rdata;
        i_rdata_valid = 1;
        
        // Check data forwarding after the DUT has sampled the read data
        @(negedge i_clk);
        if (o_rdata !== expected_rdata) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata = %h, expected %h", 
                   test_name, o_rdata, expected_rdata);
        end
        
        // Check acknowledgment (may be asserted on the same or next cycle)
        if (o_ack !== 1) begin
            // Wait one more cycle if ack is not yet asserted
            @(negedge i_clk);
            if (o_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", test_name);
            end
        end
        
        // Clear read data valid
        i_rdata_valid = 0;
        i_rdata = 128'h0;
        
        // Wait for ack to deassert
        @(negedge i_clk);
        if (o_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not deasserted", test_name);
        end
    endtask
    
    // Test valid zero read data
    task automatic test_valid_zero_read_data();
        $display("Testing valid_zero_read_data...");
        do_read(32'h0000_1000, 128'h0000_0000_0000_0000_0000_0000_0000_0000, "valid_zero_read_data");
    endtask
    
    // Test valid nonzero read data
    task automatic test_valid_nonzero_read_data();
        logic [127:0] test_data;
        test_data = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
        $display("Testing valid_nonzero_read_data...");
        do_read(32'h0000_2000, test_data, "valid_nonzero_read_data");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;
        
        // Wait for reset/initialization
        repeat (3) @(negedge i_clk);
        
        // Run tests
        test_valid_zero_read_data();
        test_valid_nonzero_read_data();
        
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

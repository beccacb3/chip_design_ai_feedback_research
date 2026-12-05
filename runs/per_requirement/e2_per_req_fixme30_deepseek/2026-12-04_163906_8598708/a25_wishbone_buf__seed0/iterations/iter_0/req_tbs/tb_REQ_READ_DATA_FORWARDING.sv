`timescale 1ns/1ps

module tb_REQ_READ_DATA_FORWARDING;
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

    // Test task: perform a read operation and check data forwarding
    task automatic do_read(input [127:0] expected_data, input string test_name);
        // Drive read request
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_1000;
        i_wdata = 0;
        i_be = 16'hFFFF;
        
        // Wait for request to be accepted
        @(negedge i_clk);
        i_req = 0;
        
        // Wait for o_valid to indicate read in progress
        wait(o_valid == 1);
        
        // Provide read data
        @(negedge i_clk);
        i_rdata = expected_data;
        i_rdata_valid = 1;
        
        // Wait for ack
        @(negedge i_clk);
        i_rdata_valid = 0;
        
        // Check ack and data
        if (o_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", test_name);
        end
        
        if (o_rdata !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected %h, got %h", 
                   test_name, expected_data, o_rdata);
        end
        
        // Wait for ack to deassert
        @(negedge i_clk);
        if (o_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not deasserted", test_name);
        end
    endtask

    // Test 1: Valid zero read data
    task automatic test_valid_zero_read_data();
        $display("Starting test: valid_zero_read_data");
        do_read(128'h0000_0000_0000_0000_0000_0000_0000_0000, "valid_zero_read_data");
        $display("Completed test: valid_zero_read_data");
    endtask

    // Test 2: Valid nonzero read data
    task automatic test_valid_nonzero_read_data();
        logic [127:0] test_data;
        test_data = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
        $display("Starting test: valid_nonzero_read_data");
        do_read(test_data, "valid_nonzero_read_data");
        $display("Completed test: valid_nonzero_read_data");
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

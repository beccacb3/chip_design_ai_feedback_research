`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_valid not asserted for read request", test_name); end
        end
        if (o_write !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_write not 0 for read request", test_name); end
        end
        if (o_addr !== 32'h0000_1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_addr mismatch", test_name); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_rdata mismatch. Expected %h, got %h", 
                   test_name, expected_data, o_rdata); end
        end
        if (!o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_ack not asserted after read data valid", test_name); end
        end
        
        // Clear read data valid
        @(negedge i_clk);
        i_rdata_valid = 0;
        i_rdata = '0;
        
        // Wait for ack to deassert
        @(posedge i_clk);
        #1;
        if (o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_ack not deasserted after read completion", test_name); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Test timeout"); end
end

endmodule

// ===== Requirement Group: REQ_BUSY_READING_STATE =====
module tb_REQ_BUSY_READING_STATE;
    reg __req_done = 1'b0;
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
    int test_count = 0;

    // Task to apply a read request and wait for it to be presented
    task apply_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 0;
        
        // Wait for o_valid to go high (request presented)
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after read request"); end
        end
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low for read request"); end
        end
        if (o_addr !== addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_addr mismatch after read request"); end
        end
        
        // Now accept the request
        @(negedge i_clk);
        i_accepted = 1;
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
    endtask

    // Task to provide read data and check completion
    task provide_read_data(input [127:0] data);
        @(negedge i_clk);
        i_rdata = data;
        i_rdata_valid = 1;
        
        // Wait for the DUT to process the data
        @(posedge i_clk);
        #1;
        if (o_rdata !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read data valid"); end
        end
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read data valid"); end
        end
        
        // Check that busy_reading is cleared (o_valid should be low)
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion"); end
        end
        
        @(negedge i_clk);
        i_rdata_valid = 0;
        i_rdata = 0;
    endtask

    // Task to check busy_reading_set scenario
    task check_busy_reading_set();
        $display("Checking busy_reading_set scenario...");
        
        // Apply read request and verify it's presented
        apply_read_request(32'h0000_1000);
        
        test_count++;
        $display("  busy_reading_set check passed");
    endtask

    // Task to check busy_reading_clear scenario
    task check_busy_reading_clear();
        $display("Checking busy_reading_clear scenario...");
        
        // Provide read data to complete the transaction
        provide_read_data(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF);
        
        test_count++;
        $display("  busy_reading_clear check passed");
    endtask

    // Task to verify module is ready for new transactions
    task check_ready_for_new_transaction();
        $display("Checking module ready for new transaction...");
        
        // Apply a new read request to verify module is ready
        apply_read_request(32'h0000_2000);
        
        // Complete this read
        provide_read_data(128'h0000_0000_0000_0000_0000_0000_0000_0000);
        
        test_count++;
        $display("  ready_for_new_transaction check passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        
        // Wait for reset/initialization
        repeat (3) @(posedge i_clk);
        
        // Run test scenarios
        check_busy_reading_set();
        check_busy_reading_clear();
        check_ready_for_new_transaction();
        
        // All tests passed
        $display("PASS: [REQ_BUSY_READING_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Test timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();

    initial begin
        wait (u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

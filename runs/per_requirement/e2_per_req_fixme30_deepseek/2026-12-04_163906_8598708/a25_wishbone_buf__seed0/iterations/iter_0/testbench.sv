`timescale 1ns/1ps

// ===== Requirement Group: REQ_BUFFER_POP_FORWARDING =====
module tb_REQ_BUFFER_POP_FORWARDING;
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

// Task to apply a write request
task apply_write_req(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
endtask

// Task to accept a request on the bus
task accept_bus();
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
endtask

// Task to check output matches expected
task check_output(input [127:0] exp_wdata, input [15:0] exp_be, input [31:0] exp_addr, input exp_write);
    if (o_wdata !== exp_wdata) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected %h, got %h", exp_wdata, o_wdata); end
    if (o_be !== exp_be) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected %h, got %h", exp_be, o_be); end
    if (o_addr !== exp_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch. Expected %h, got %h", exp_addr, o_addr); end
    if (o_write !== exp_write) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch. Expected %h, got %h", exp_write, o_write); end
endtask

// Test 1: pop_buffered_request
task test_pop_buffered_request();
    $display("Starting test: pop_buffered_request");
    
    // Reset state by waiting a few cycles
    repeat(3) @(negedge i_clk);
    
    // Push first write request
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1111_2222, 16'hFFFF, 32'h0000_1000);
    
    // Check that output reflects the buffered request
    check_output(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1111_2222, 16'hFFFF, 32'h0000_1000, 1'b1);
    
    // Accept the request on the bus (this should pop the buffer)
    accept_bus();
    
    // After pop, output should reflect the input (no buffered data)
    @(negedge i_clk);
    if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after pop"); end
    
    // Push second write request to verify buffer is empty
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h0F0F, 32'h0000_2000);
    check_output(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h0F0F, 32'h0000_2000, 1'b1);
    
    // Accept and pop
    accept_bus();
    
    $display("Test pop_buffered_request passed");
endtask

// Test 2: pop_with_multiple_buffered
task test_pop_with_multiple_buffered();
    $display("Starting test: pop_with_multiple_buffered");
    
    // Reset state
    repeat(3) @(negedge i_clk);
    
    // Push first write request
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFF00, 32'h0000_3000);
    
    // Push second write request (buffer should now have 2 entries)
    apply_write_req(128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'h00FF, 32'h0000_4000);
    
    // Check output shows first buffered request
    check_output(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFF00, 32'h0000_3000, 1'b1);
    
    // Accept first request (pop first entry)
    accept_bus();
    
    // Check output now shows second buffered request
    @(negedge i_clk);
    check_output(128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'h00FF, 32'h0000_4000, 1'b1);
    
    // Accept second request (pop second entry)
    accept_bus();
    
    // Buffer should now be empty
    @(negedge i_clk);
    if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after popping all entries"); end
    
    $display("Test pop_with_multiple_buffered passed");
endtask

// Main test flow
initial begin
    // Wait for reset
    repeat(5) @(negedge i_clk);
    
    // Run tests
    test_pop_buffered_request();
    test_pop_with_multiple_buffered();
    
    // All tests passed
    $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Test timeout"); end
end

endmodule

// ===== Requirement Group: REQ_ACK_OWED_MANAGEMENT =====
module tb_REQ_ACK_OWED_MANAGEMENT;
    reg __req_done = 1'b0;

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

// Testbench tasks
task wait_clk;
    @(posedge i_clk);
    #1;
endtask

task reset_dut;
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
    repeat(2) wait_clk();
endtask

// Test: ack_owed_set
// Write request pushed while o_ack is low -> ack_owed should be set
task test_ack_owed_set;
    // Reset DUT
    reset_dut();
    
    // Drive a write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_1000;
    
    // Wait for clock edge
    wait_clk();
    
    // Check that o_ack is low (write is buffered, not immediately acknowledged)
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low when write is buffered"); end
    end
    
    // Check that o_valid is high (request is valid)
    if (o_valid !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_valid should be high when write is buffered"); end
    end
    
    // Check that the write data is correctly buffered
    if (o_wdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_wdata mismatch"); end
    end
    
    if (o_addr !== 32'h0000_1000) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_addr mismatch"); end
    end
    
    if (o_be !== 16'hFFFF) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_be mismatch"); end
    end
    
    if (o_write !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_write should be high for write request"); end
    end
    
    // Now accept the write request
    i_accepted = 1;
    wait_clk();
    
    // Check that o_ack is now high (acknowledgment for the buffered write)
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be high after write accepted"); end
    end
    
    // Clear the request
    i_req = 0;
    i_accepted = 0;
    wait_clk();
    
    // Check that o_ack is low again (acknowledgment cleared)
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after acknowledgment cleared"); end
    end
    
    $display("  ack_owed_set test passed");
endtask

// Test: ack_owed_clear
// After ack_owed is set, it should be cleared when o_ack is asserted and no new request
task test_ack_owed_clear;
    // Reset DUT
    reset_dut();
    
    // First, set up a write request to create ack_owed
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
    i_be = 16'h0F0F;
    i_addr = 32'h2000_0000;
    
    wait_clk();
    
    // Accept the write
    i_accepted = 1;
    wait_clk();
    
    // Now o_ack should be high
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be high after write accepted"); end
    end
    
    // Clear request and acceptance
    i_req = 0;
    i_accepted = 0;
    wait_clk();
    
    // o_ack should be low now (ack_owed cleared)
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after ack_owed cleared"); end
    end
    
    // Verify no pending acknowledgment remains by sending another write
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
    i_be = 16'h00FF;
    i_addr = 32'h3000_0000;
    
    wait_clk();
    
    // o_ack should be low (new write buffered, not acknowledged yet)
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low for new buffered write"); end
    end
    
    // Accept this write
    i_accepted = 1;
    wait_clk();
    
    // o_ack should be high
    if (o_ack !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be high after second write accepted"); end
    end
    
    // Clear
    i_req = 0;
    i_accepted = 0;
    wait_clk();
    
    $display("  ack_owed_clear test passed");
endtask

// Main test sequence
initial begin
    $display("Starting REQ_ACK_OWED_MANAGEMENT tests...");
    
    test_ack_owed_set();
    test_ack_owed_clear();
    
    $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test timeout"); end
end

endmodule

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", test_name); end
        end
        
        if (o_rdata !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected %h, got %h", 
                   test_name, expected_data, o_rdata); end
        end
        
        // Wait for ack to deassert
        @(negedge i_clk);
        if (o_ack !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not deasserted", test_name); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Test timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_BUFFER_POP_FORWARDING u_REQ_BUFFER_POP_FORWARDING();
    tb_REQ_ACK_OWED_MANAGEMENT u_REQ_ACK_OWED_MANAGEMENT();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();

    initial begin
        wait (u_REQ_BUFFER_POP_FORWARDING.__req_done && u_REQ_ACK_OWED_MANAGEMENT.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

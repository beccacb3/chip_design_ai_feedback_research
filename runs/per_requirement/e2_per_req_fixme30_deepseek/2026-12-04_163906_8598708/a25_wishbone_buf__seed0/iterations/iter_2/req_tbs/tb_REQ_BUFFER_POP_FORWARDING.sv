`timescale 1ns/1ps

module tb_REQ_BUFFER_POP_FORWARDING;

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
    if (o_wdata !== exp_wdata) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected %h, got %h", exp_wdata, o_wdata);
    if (o_be !== exp_be) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected %h, got %h", exp_be, o_be);
    if (o_addr !== exp_addr) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch. Expected %h, got %h", exp_addr, o_addr);
    if (o_write !== exp_write) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch. Expected %h, got %h", exp_write, o_write);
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
    if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after pop");
    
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
    if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after popping all entries");
    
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
    $finish;
end

// Timeout watchdog
initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Test timeout");
end

endmodule

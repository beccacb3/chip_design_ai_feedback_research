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

// Task to apply a read request
task apply_read_req(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
endtask

// Task to accept current output - hold i_accepted until o_valid goes low
task accept_output();
    int timeout = 0;
    @(negedge i_clk);
    i_accepted = 1;
    // Wait for o_valid to go low (pop occurred)
    while (o_valid && timeout < 20) begin
        @(negedge i_clk);
        timeout++;
    end
    if (timeout >= 20) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Timeout waiting for pop");
    i_accepted = 0;
    @(negedge i_clk);
endtask

// Task to provide read data
task provide_read_data(input [127:0] rdata);
    @(negedge i_clk);
    i_rdata = rdata;
    i_rdata_valid = 1;
    @(negedge i_clk);
    i_rdata_valid = 0;
endtask

// Task to verify output matches expected values
task check_output(input logic exp_write, input [127:0] exp_wdata, 
                  input [15:0] exp_be, input [31:0] exp_addr, 
                  input string label);
    if (o_write !== exp_write) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] %s o_write mismatch", label);
    if (o_wdata !== exp_wdata) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] %s o_wdata mismatch", label);
    if (o_be !== exp_be) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] %s o_be mismatch", label);
    if (o_addr !== exp_addr) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] %s o_addr mismatch", label);
endtask

// Test 1: pop_buffered_request
task test_pop_buffered_request();
    $display("Running test: pop_buffered_request");
    
    // Push first write request
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hFFFF, 32'h0000_1000);
    
    // Wait for output to be valid
    wait (o_valid);
    
    // Verify output matches buffered request
    check_output(1'b1, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hFFFF, 32'h0000_1000, "Single buffered");
    
    // Accept the output - this will wait for pop
    accept_output();
    
    // After acceptance, output should no longer be valid (buffer empty)
    if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid still high after pop");
    
    $display("Test pop_buffered_request passed");
endtask

// Test 2: pop_with_multiple_buffered
task test_pop_with_multiple_buffered();
    $display("Running test: pop_with_multiple_buffered");
    
    // Push first write request
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF, 32'h0000_2000);
    
    // Push second write request
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFF00, 32'h0000_3000);
    
    // Wait for first output to be valid
    wait (o_valid);
    
    // Verify first output
    check_output(1'b1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF, 32'h0000_2000, "First buffered");
    
    // Accept first output
    accept_output();
    
    // Wait for second output to be valid
    wait (o_valid);
    
    // Verify second output
    check_output(1'b1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFF00, 32'h0000_3000, "Second buffered");
    
    // Accept second output
    accept_output();
    
    // After accepting second, buffer should be empty
    if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid still high after second pop");
    
    $display("Test pop_with_multiple_buffered passed");
endtask

// Test 3: pop with read request interleaved
task test_pop_with_read_interleaved();
    $display("Running test: pop_with_read_interleaved");
    
    // Push write request
    apply_write_req(128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'h0F0F, 32'h0000_4000);
    
    // Push read request
    apply_read_req(32'h0000_5000);
    
    // Wait for write output to be valid
    wait (o_valid);
    
    // Verify write output
    check_output(1'b1, 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'h0F0F, 32'h0000_4000, "Write interleaved");
    
    // Accept write output
    accept_output();
    
    // Wait for read output to be valid
    wait (o_valid);
    
    // Verify read output
    check_output(1'b0, 128'h0, 16'h0, 32'h0000_5000, "Read interleaved");
    
    // Provide read data
    provide_read_data(128'hFEED_FACE_CAFE_BABE_DEAD_BEEF_0123_4567);
    
    // Check read data output
    @(negedge i_clk);
    if (o_rdata !== 128'hFEED_FACE_CAFE_BABE_DEAD_BEEF_0123_4567) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_rdata mismatch");
    
    $display("Test pop_with_read_interleaved passed");
endtask

// Test 4: pop with back-to-back accepts
task test_pop_back_to_back();
    $display("Running test: pop_back_to_back");
    
    // Push first write
    apply_write_req(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h0000_6000);
    
    // Push second write
    apply_write_req(128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F, 16'h5555, 32'h0000_7000);
    
    // Accept first output
    wait (o_valid);
    check_output(1'b1, 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h0000_6000, "Back-to-back first");
    accept_output();
    
    // Accept second output immediately
    wait (o_valid);
    check_output(1'b1, 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F, 16'h5555, 32'h0000_7000, "Back-to-back second");
    accept_output();
    
    // Verify buffer empty
    if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid still high after back-to-back pops");
    
    $display("Test pop_back_to_back passed");
endtask

// Test 5: pop with buffer full and new request
task test_pop_with_new_request();
    $display("Running test: pop_with_new_request");
    
    // Push first write
    apply_write_req(128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h1111, 32'h0000_8000);
    
    // Push second write
    apply_write_req(128'h5555_5555_6666_6666_7777_7777_8888_8888, 16'h2222, 32'h0000_9000);
    
    // Accept first output
    wait (o_valid);
    check_output(1'b1, 128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h1111, 32'h0000_8000, "New request first");
    accept_output();
    
    // Push third write
    apply_write_req(128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC, 16'h3333, 32'h0000_A000);
    
    // Wait for second output
    wait (o_valid);
    
    // Verify second output
    check_output(1'b1, 128'h5555_5555_6666_6666_7777_7777_8888_8888, 16'h2222, 32'h0000_9000, "New request second");
    
    // Accept second output
    accept_output();
    
    // Wait for third output
    wait (o_valid);
    
    // Verify third output
    check_output(1'b1, 128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC, 16'h3333, 32'h0000_A000, "New request third");
    
    // Accept third output
    accept_output();
    
    $display("Test pop_with_new_request passed");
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
    
    // Wait for reset
    @(negedge i_clk);
    @(negedge i_clk);
    
    // Run tests
    test_pop_buffered_request();
    test_pop_with_multiple_buffered();
    test_pop_with_read_interleaved();
    test_pop_back_to_back();
    test_pop_with_new_request();
    
    // All tests passed
    $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
    $finish;
end

// Timeout watchdog
initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Testbench timeout");
end

endmodule

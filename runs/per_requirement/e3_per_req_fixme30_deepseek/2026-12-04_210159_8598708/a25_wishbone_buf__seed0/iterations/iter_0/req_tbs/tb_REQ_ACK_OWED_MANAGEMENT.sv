`timescale 1ns/1ps

module tb_REQ_ACK_OWED_MANAGEMENT;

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
task apply_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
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
task apply_read(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
endtask

// Task to wait for ack
task wait_for_ack();
    wait(o_ack == 1);
    @(negedge i_clk);
endtask

// Task to check ack_owed behavior
task check_ack_owed_set();
    $display("Checking ack_owed_set scenario...");
    
    // Reset state by ensuring buffer is empty
    // First, drain any pending operations
    repeat(10) @(negedge i_clk);
    
    // Apply a write request when buffer is empty
    // This should push to buffer and set ack_owed
    apply_write(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_1000);
    
    // Check that ack is not immediately asserted (buffer not empty, no pop)
    @(negedge i_clk);
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 0 after buffering write");
    end
    
    // Now pop the buffer by asserting i_accepted
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // After pop, ack should be asserted (ack_owed cleared)
    @(negedge i_clk);
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 1 after pop");
    end
    
    // Wait for ack to deassert
    wait_for_ack();
    
    $display("ack_owed_set scenario passed");
endtask

task check_ack_owed_clear();
    $display("Checking ack_owed_clear scenario...");
    
    // Reset state
    repeat(10) @(negedge i_clk);
    
    // Apply a write request
    apply_write(128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210, 16'h0F0F, 32'h2000_0000);
    
    // Pop the buffer
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is asserted
    @(negedge i_clk);
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should be 1 after pop");
    end
    
    // Now apply a new request while ack is asserted
    // This should not set ack_owed again
    apply_write(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'h3000_0000);
    
    // Check that ack is still asserted (new write directly acknowledged)
    @(negedge i_clk);
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should remain 1 for new write");
    end
    
    // Wait for ack to deassert
    wait_for_ack();
    
    $display("ack_owed_clear scenario passed");
endtask

// Main test sequence
initial begin
    $display("Starting REQ_ACK_OWED_MANAGEMENT tests...");
    
    // Wait for reset
    repeat(5) @(negedge i_clk);
    
    // Test ack_owed_set
    check_ack_owed_set();
    
    // Test ack_owed_clear
    check_ack_owed_clear();
    
    // Additional corner case: multiple writes to fill buffer
    $display("Checking buffer full scenario...");
    repeat(10) @(negedge i_clk);
    
    // Fill buffer with two writes
    apply_write(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'h4000_0000);
    apply_write(128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'hFFFF, 32'h4000_0010);
    
    // Check buffer is full (ack should not be asserted)
    @(negedge i_clk);
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: o_ack should be 0 when buffer is full");
    end
    
    // Pop first entry
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is asserted for first entry
    @(negedge i_clk);
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: o_ack should be 1 after first pop");
    end
    
    // Wait for ack to deassert
    wait_for_ack();
    
    // Pop second entry
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is asserted for second entry
    @(negedge i_clk);
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: o_ack should be 1 after second pop");
    end
    
    wait_for_ack();
    
    $display("Buffer full scenario passed");
    
    // Test read request doesn't affect ack_owed
    $display("Checking read request doesn't set ack_owed...");
    repeat(10) @(negedge i_clk);
    
    apply_read(32'h5000_0000);
    
    // Check ack is not asserted for read
    @(negedge i_clk);
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] read_req: o_ack should be 0 for read request");
    end
    
    // Complete read
    @(negedge i_clk);
    i_rdata_valid = 1;
    i_rdata = 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;
    @(negedge i_clk);
    i_rdata_valid = 0;
    
    // Check ack is asserted for read completion
    @(negedge i_clk);
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] read_req: o_ack should be 1 after read data valid");
    end
    
    wait_for_ack();
    
    $display("Read request scenario passed");
    
    // All tests passed
    $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test timeout");
end

endmodule

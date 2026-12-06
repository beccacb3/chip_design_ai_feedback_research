`timescale 1ns/1ps

module tb_REQ_ACK_OWED_MANAGEMENT;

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
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low when write is buffered");
    end
    
    // Check that o_valid is high (request is valid)
    if (o_valid !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_valid should be high when write is buffered");
    end
    
    // Check that the write data is correctly buffered
    if (o_wdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_wdata mismatch");
    end
    
    if (o_addr !== 32'h0000_1000) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_addr mismatch");
    end
    
    if (o_be !== 16'hFFFF) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_be mismatch");
    end
    
    if (o_write !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_write should be high for write request");
    end
    
    // Now accept the write request
    i_accepted = 1;
    wait_clk();
    
    // Check that o_ack is now high (acknowledgment for the buffered write)
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be high after write accepted");
    end
    
    // Clear the request
    i_req = 0;
    i_accepted = 0;
    wait_clk();
    
    // Check that o_ack is low again (acknowledgment cleared)
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after acknowledgment cleared");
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
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be high after write accepted");
    end
    
    // Clear request and acceptance
    i_req = 0;
    i_accepted = 0;
    wait_clk();
    
    // o_ack should be low now (ack_owed cleared)
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after ack_owed cleared");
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
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low for new buffered write");
    end
    
    // Accept this write
    i_accepted = 1;
    wait_clk();
    
    // o_ack should be high
    if (o_ack !== 1) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be high after second write accepted");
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
    $finish;
end

// Timeout watchdog
initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test timeout");
end

endmodule

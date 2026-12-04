`timescale 1ns/1ps

module tb_REQ_ACK_OWED_MANAGEMENT;

// DUT instantiation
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
int test_id = 0;

// Task to apply a write request
task apply_write_req(input [127:0] wdata, input [15:0] be, input [31:0] addr);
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
endtask

// Task to wait for ack with timeout
task wait_for_ack();
    int wait_count = 0;
    while (o_ack !== 1) begin
        @(posedge i_clk);
        wait_count++;
        if (wait_count > 20) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Timeout waiting for o_ack");
        end
    end
    @(negedge i_clk);
    #1;
endtask

// Task to process buffered write and wait for ack
task process_buffered_write();
    // Wait for o_valid to indicate buffered write is presented
    int wait_count = 0;
    while (o_valid !== 1 || o_write !== 1) begin
        @(posedge i_clk);
        wait_count++;
        if (wait_count > 20) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Timeout waiting for buffered write presentation");
        end
    end
    
    // Assert i_accepted to accept the write
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Wait for ack to be asserted
    wait_for_ack();
endtask

// Task to check ack_owed set behavior
task check_ack_owed_set();
    // Scenario: Write request pushed while o_ack is low
    // This should set ack_owed_r internally
    
    // Ensure o_ack is low initially
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low at start of ack_owed_set test");
    end
    
    // Apply write request
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1234_5678, 16'hFFFF, 32'h0000_1000);
    
    // After request, o_ack should be low (write is buffered, not immediately acked)
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after buffering write (ack_owed set)");
    end
    
    // Process the buffered write
    process_buffered_write();
    
    // After ack, verify o_ack goes low again
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should return low after ack_owed cleared");
    end
endtask

task check_ack_owed_clear();
    // Scenario: ack_owed is set, then cleared when o_ack is asserted with no new request
    
    // First, set up a write that will be buffered
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'h0000_2000);
    
    // Verify o_ack is low (ack_owed set)
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after buffering write in ack_owed_clear test");
    end
    
    // Process the buffered write
    process_buffered_write();
    
    // At this point, ack_owed should be cleared
    // Verify o_ack goes low after the ack cycle
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after ack_owed cleared");
    end
    
    // Now verify that a new write without processing doesn't immediately ack
    // This confirms ack_owed is properly managed
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h0F0F, 32'h0000_3000);
    
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low for second buffered write");
    end
    
    // Process second write
    process_buffered_write();
    
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after second ack_owed cleared");
    end
endtask

// Main test sequence
initial begin
    // Reset state
    @(negedge i_clk);
    #1;
    
    // Test 1: ack_owed_set
    test_id = 1;
    check_ack_owed_set();
    
    // Test 2: ack_owed_clear
    test_id = 2;
    check_ack_owed_clear();
    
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

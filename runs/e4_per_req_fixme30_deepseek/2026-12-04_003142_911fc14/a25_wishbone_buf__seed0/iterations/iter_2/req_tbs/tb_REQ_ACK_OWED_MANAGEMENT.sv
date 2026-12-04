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
    @(negedge i_clk);
    #1;
endtask

// Task to wait for o_valid and o_write to be high (buffered write presented)
task wait_for_buffered_write_presented();
    int wait_count = 0;
    while (!(o_valid === 1 && o_write === 1)) begin
        @(posedge i_clk);
        wait_count++;
        if (wait_count > 20) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Timeout waiting for buffered write presentation");
        end
    end
    @(negedge i_clk);
    #1;
endtask

// Task to accept the buffered write and wait for o_ack
task accept_and_wait_for_ack();
    // Assert i_accepted to accept the write
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Wait for o_ack to assert
    int wait_count = 0;
    while (o_ack !== 1) begin
        @(posedge i_clk);
        wait_count++;
        if (wait_count > 20) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Timeout waiting for o_ack after i_accepted");
        end
    end
    @(negedge i_clk);
    #1;
endtask

// Task to verify o_ack returns low after ack cycle
task verify_ack_low_after_cycle();
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after ack cycle");
    end
endtask

// Task to check ack_owed set behavior
task check_ack_owed_set();
    // Ensure o_ack is low initially
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low at start of ack_owed_set test");
    end
    
    // Apply write request - this should set ack_owed internally
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1234_5678, 16'hFFFF, 32'h0000_1000);
    
    // After request, o_ack should be low (write is buffered, ack_owed set)
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after buffering write (ack_owed set)");
    end
    
    // Wait for buffered write to be presented on outputs
    wait_for_buffered_write_presented();
    
    // Accept the write and wait for o_ack
    accept_and_wait_for_ack();
    
    // Verify o_ack returns low after ack cycle
    verify_ack_low_after_cycle();
endtask

task check_ack_owed_clear();
    // First, set up a write that will be buffered
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'h0000_2000);
    
    // Verify o_ack is low (ack_owed set)
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after buffering write in ack_owed_clear test");
    end
    
    // Wait for buffered write to be presented
    wait_for_buffered_write_presented();
    
    // Accept the write and wait for o_ack
    accept_and_wait_for_ack();
    
    // Verify o_ack returns low after ack cycle (ack_owed cleared)
    verify_ack_low_after_cycle();
    
    // Now verify a new write without processing doesn't immediately ack
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h0F0F, 32'h0000_3000);
    
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low for second buffered write");
    end
    
    // Wait for second buffered write to be presented
    wait_for_buffered_write_presented();
    
    // Accept second write and wait for o_ack
    accept_and_wait_for_ack();
    
    // Verify o_ack returns low after second ack cycle
    verify_ack_low_after_cycle();
endtask

// Main test sequence
initial begin
    // Wait for initial state to settle
    @(negedge i_clk);
    #1;
    
    // Test 1: ack_owed_set
    check_ack_owed_set();
    
    // Test 2: ack_owed_clear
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

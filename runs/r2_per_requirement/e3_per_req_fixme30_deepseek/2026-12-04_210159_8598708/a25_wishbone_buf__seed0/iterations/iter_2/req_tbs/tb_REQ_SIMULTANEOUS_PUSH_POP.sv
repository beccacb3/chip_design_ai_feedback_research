`timescale 1ns/1ps

module tb_REQ_SIMULTANEOUS_PUSH_POP;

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

// Task to issue a write request without pop
task issue_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    begin
        @(posedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        i_accepted = 0;
        @(posedge i_clk);
        i_req = 0;
        i_write = 0;
    end
endtask

// Task to issue a write request with simultaneous pop
// First presents the new request, then asserts i_accepted on next cycle
task issue_write_with_pop(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    begin
        // Present new write request
        @(posedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        i_accepted = 0;
        
        // Wait one cycle for DUT to register the push
        @(posedge i_clk);
        
        // Now assert i_accepted to pop the existing entry
        i_accepted = 1;
        
        // Wait for the pop to take effect
        @(posedge i_clk);
        i_req = 0;
        i_write = 0;
        i_accepted = 0;
    end
endtask

// Task to check output matches expected values
task check_output(input [31:0] exp_addr, input [127:0] exp_data, input exp_write);
    begin
        if (o_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong address, expected 0x%08h, got 0x%08h", exp_addr, o_addr);
        end
        if (o_wdata !== exp_data) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong data, expected 0x%032h, got 0x%032h", exp_data, o_wdata);
        end
        if (o_write !== exp_write) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong write signal, expected %0d, got %0d", exp_write, o_write);
        end
    end
endtask

// Test stimulus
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
    
    // Wait for initialization
    @(posedge i_clk);
    @(posedge i_clk);
    
    // Test 1: Fill buffer with first write request
    issue_write(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hFFFF, 32'h0000_1000);
    
    // Check first write is acknowledged
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First write not acknowledged");
    end
    
    // Wait for buffer to settle
    @(posedge i_clk);
    @(posedge i_clk);
    
    // Test 2: Simultaneous push and pop
    // Push second write while first is being popped
    issue_write_with_pop(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000);
    
    // Check that second write is acknowledged (pushed)
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second write not acknowledged during simultaneous push/pop");
    end
    
    // Check that the first request is being output (popped)
    check_output(32'h0000_1000, 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 1'b1);
    
    // Wait for the popped request to complete
    @(posedge i_clk);
    @(posedge i_clk);
    
    // Test 3: Verify buffer still has one entry (the second write)
    // Try to push a third write - should be accepted since buffer has space
    issue_write(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF, 32'h0000_3000);
    
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third write not acknowledged, buffer may be full");
    end
    
    // Now try to push a fourth write - should fail (buffer full)
    issue_write(128'h9999_8888_7777_6666_5555_4444_3333_2222, 16'hF0F0, 32'h0000_4000);
    
    if (o_ack !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Fourth write should not be acknowledged (buffer full)");
    end
    
    // Test 4: Verify simultaneous push/pop with buffer full
    // Pop one entry and push another simultaneously
    issue_write_with_pop(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h0000_5000);
    
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Write during full-buffer simultaneous push/pop not acknowledged");
    end
    
    // Verify the popped entry was the second write
    check_output(32'h0000_2000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 1'b1);
    
    // Test 5: Verify buffer state after operations
    // Should have 2 entries now (third and fourth writes)
    // Try to push another - should fail
    issue_write(128'hFFFF_0000_FFFF_0000_FFFF_0000_FFFF_0000, 16'h5555, 32'h0000_6000);
    
    if (o_ack !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer should be full, write should not be acknowledged");
    end
    
    // Test 6: Final simultaneous push/pop to verify count remains stable
    issue_write_with_pop(128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F, 16'h00FF, 32'h0000_7000);
    
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Final simultaneous push/pop write not acknowledged");
    end
    
    // Verify the popped entry
    check_output(32'h0000_3000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 1'b1);
    
    // Wait for all operations to settle
    repeat (4) @(posedge i_clk);
    
    $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
    $finish;
end

endmodule

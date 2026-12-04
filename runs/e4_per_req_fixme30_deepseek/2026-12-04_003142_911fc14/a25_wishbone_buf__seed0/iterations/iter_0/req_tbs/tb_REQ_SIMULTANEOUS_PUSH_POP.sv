`timescale 1ns/1ps

module tb_REQ_SIMULTANEOUS_PUSH_POP;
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
        @(posedge i_clk);
        #1;

        // Test 1: Simultaneous push and pop
        // Step 1: Fill buffer with first write request
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_1000;
        @(posedge i_clk);
        #1;
        i_req = 0;
        
        // Wait for first request to be accepted
        wait(o_ack == 1);
        @(posedge i_clk);
        #1;
        
        // Step 2: Add second write request to fill buffer
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_2000;
        @(posedge i_clk);
        #1;
        i_req = 0;
        
        // Wait for second request to be accepted
        wait(o_ack == 1);
        @(posedge i_clk);
        #1;
        
        // Step 3: Now buffer should be full (2 entries)
        // Issue a new write request (push) while accepting the first buffered request (pop)
        // This should happen simultaneously
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'h00FF;
        i_addr = 32'h0000_3000;
        i_accepted = 1; // Accept the first buffered request
        
        // Sample at next clock edge
        @(posedge i_clk);
        #1;
        
        // Check that the buffer still has 2 entries (push and pop cancel out)
        // We can verify this by checking that the next request can be accepted
        // and that the output reflects the second buffered request
        if (o_addr !== 32'h0000_2000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output address mismatch after simultaneous push/pop. Expected 0x00002000, got 0x%08h", o_addr);
        end
        
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output data mismatch after simultaneous push/pop");
        end
        
        if (o_be !== 16'h0F0F) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output byte enable mismatch after simultaneous push/pop");
        end
        
        if (o_write !== 1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output write signal mismatch after simultaneous push/pop");
        end
        
        // Step 4: Verify that the new request was buffered by checking it appears after the second one
        // Deassert accepted to stop popping
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Now accept the second buffered request
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        // The third request should now be at the output
        if (o_addr !== 32'h0000_3000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third request not properly buffered. Expected 0x00003000, got 0x%08h", o_addr);
        end
        
        if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third request data not properly buffered");
        end
        
        if (o_be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third request byte enable not properly buffered");
        end
        
        // Step 5: Verify buffer is now empty after accepting the third request
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Try to issue a new request - should be accepted immediately
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_4000;
        @(posedge i_clk);
        #1;
        
        if (o_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer not empty after processing all requests");
        end
        
        i_req = 0;
        i_accepted = 0;
        
        // Wait a few cycles to ensure all operations settle
        repeat (3) @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        $finish;
    end

    // Monitor for unexpected ack behavior
    always @(posedge i_clk) begin
        if (o_ack && !i_req && !i_accepted) begin
            // This is fine - ack can be for a buffered request
        end
    end

endmodule

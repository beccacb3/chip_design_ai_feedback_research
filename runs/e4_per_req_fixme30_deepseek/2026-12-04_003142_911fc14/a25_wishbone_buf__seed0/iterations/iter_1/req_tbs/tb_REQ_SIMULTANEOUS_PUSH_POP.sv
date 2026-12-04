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

    // Task to wait for ack with timeout
    task wait_for_ack(input int timeout_cycles);
        int count;
        count = 0;
        while (!o_ack && count < timeout_cycles) begin
            @(posedge i_clk);
            #1;
            count++;
        end
        if (!o_ack) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Timeout waiting for ack");
        end
    endtask

    // Task to issue a write request
    task issue_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);
        #1;
        i_req = 0;
    endtask

    // Task to check output matches expected
    task check_output(input [127:0] exp_wdata, input [15:0] exp_be, input [31:0] exp_addr, input exp_write);
        if (o_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Address mismatch. Expected 0x%08h, got 0x%08h", exp_addr, o_addr);
        end
        if (o_wdata !== exp_wdata) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Data mismatch");
        end
        if (o_be !== exp_be) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Byte enable mismatch");
        end
        if (o_write !== exp_write) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Write signal mismatch");
        end
    endtask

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

        // Wait for initialization
        @(posedge i_clk);
        #1;

        // Step 1: Fill buffer with first write request
        issue_write(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hFFFF, 32'h0000_1000);
        
        // Accept the first request to pop it
        i_accepted = 1;
        wait_for_ack(10);
        @(posedge i_clk);
        #1;
        i_accepted = 0;

        // Step 2: Add second write request to fill buffer
        issue_write(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000);
        
        // Accept the second request
        i_accepted = 1;
        wait_for_ack(10);
        @(posedge i_clk);
        #1;
        i_accepted = 0;

        // Step 3: Now buffer should be full (2 entries)
        // Issue a new write request (push) while accepting the first buffered request (pop)
        // This should happen simultaneously
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'h00FF;
        i_addr = 32'h0000_3000;
        i_accepted = 1; // Accept the first buffered request
        
        // Sample at next clock edge
        @(posedge i_clk);
        #1;
        
        // Check that the output reflects the second buffered request (first was popped)
        check_output(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000, 1);
        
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
        check_output(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF, 32'h0000_3000, 1);
        
        // Step 5: Verify buffer is now empty after accepting the third request
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Try to issue a new request - should be accepted immediately
        issue_write(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_4000);
        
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

endmodule

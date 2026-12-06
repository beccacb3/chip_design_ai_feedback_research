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
    
    // Task to wait for ack with timeout
    task wait_for_ack(input int timeout_cycles);
        int count;
        count = 0;
        while (o_ack !== 1'b1 && count < timeout_cycles) begin
            @(posedge i_clk);
            #1;
            count++;
        end
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Timeout waiting for acknowledgment");
        end
    endtask
    
    // Task to issue a write request with bus acceptance
    task issue_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        i_accepted = 1;  // Bus accepts the request
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_accepted = 0;
    endtask
    
    // Task to issue a read request with bus acceptance
    task issue_read(input [31:0] addr);
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 1;  // Bus accepts the request
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_accepted = 0;
    endtask
    
    // Task to pop a buffered request (assert i_accepted)
    task pop_request();
        @(posedge i_clk);
        #1;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
    endtask
    
    // Test stimulus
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
        
        // Test 1: Fill buffer with first write request
        issue_write(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hFFFF, 32'h0000_1000);
        wait_for_ack(10);
        
        // Test 2: Fill buffer with second write request
        issue_write(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h0F0F, 32'h0000_2000);
        wait_for_ack(10);
        
        // Test 3: Now buffer is full (2 entries).
        // Set up simultaneous push/pop: pop first entry while pushing third
        @(posedge i_clk);
        #1;
        i_accepted = 1;  // Bus accepts the first buffered request (pop)
        i_req = 1;       // Simultaneously push a new write request
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'h00FF;
        i_addr = 32'h0000_3000;
        
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_accepted = 0;
        
        // Check that the new request was accepted (push happened)
        wait_for_ack(10);
        
        // Check that the buffered request was forwarded (pop happened)
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffered request not forwarded during simultaneous push/pop");
        end
        
        // Check that the forwarded request is the first one (FIFO order)
        if (o_addr !== 32'h0000_1000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong address forwarded during simultaneous push/pop");
        end
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong data forwarded during simultaneous push/pop");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong byte enable forwarded during simultaneous push/pop");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Wrong write flag forwarded during simultaneous push/pop");
        end
        
        // Test 4: Verify buffer still has 2 entries (one popped, one pushed)
        // Try to push another request - should be acknowledged (buffer has space)
        issue_write(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 16'hFF00, 32'h0000_4000);
        wait_for_ack(10);
        
        // Test 5: Verify buffer now has 3 entries (should be full)
        // Try to push another request - should NOT be acknowledged (buffer full)
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hFFFF_EEEE_DDDD_CCCC_BBBB_AAAA_9999_8888;
        i_be = 16'h000F;
        i_addr = 32'h0000_5000;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        i_req = 0;
        
        // This should NOT be acknowledged since buffer is full
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer should be full after adding third entry");
        end
        
        // Test 6: Verify buffer contents after simultaneous push/pop
        // Pop all entries and verify order
        // First pop: should be second original write (0x2000)
        pop_request();
        if (o_addr !== 32'h0000_2000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First pop after simultaneous push/pop has wrong address");
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First pop after simultaneous push/pop has wrong data");
        end
        
        // Second pop: should be the pushed request (0x3000)
        pop_request();
        if (o_addr !== 32'h0000_3000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second pop after simultaneous push/pop has wrong address");
        end
        if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second pop after simultaneous push/pop has wrong data");
        end
        
        // Third pop: should be the request pushed in test 4 (0x4000)
        pop_request();
        if (o_addr !== 32'h0000_4000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third pop after simultaneous push/pop has wrong address");
        end
        if (o_wdata !== 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third pop after simultaneous push/pop has wrong data");
        end
        
        // Test 7: Verify buffer is now empty
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer should be empty after popping all entries");
        end
        
        // Test 8: Verify simultaneous push/pop with read request
        // First, add a write to buffer
        issue_write(128'h0000_0000_0000_0000_0000_0000_0000_0001, 16'h0001, 32'h0000_6000);
        wait_for_ack(10);
        
        // Now do simultaneous push/pop: pop the write, push a read
        @(posedge i_clk);
        #1;
        i_accepted = 1;
        i_req = 1;
        i_write = 0;  // Read request
        i_addr = 32'h0000_7000;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_accepted = 0;
        
        // Check read request was accepted
        wait_for_ack(10);
        
        // Check write was popped
        if (o_valid !== 1'b1 || o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Write not popped during simultaneous push/pop with read");
        end
        
        // Complete the read
        @(posedge i_clk);
        #1;
        i_rdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        i_rdata_valid = 0;
        
        // Check read data
        if (o_rdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Read data mismatch after simultaneous push/pop");
        end
        
        // Test 9: Verify buffer state after all operations
        // Buffer should be empty now
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer not empty after all operations");
        end
        
        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        $finish;
    end
    
    // Monitor for unexpected ack behavior
    always @(posedge i_clk) begin
        #1;
        if (o_ack && !i_req && !i_accepted) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Unexpected acknowledgment without request");
        end
    end
    
endmodule

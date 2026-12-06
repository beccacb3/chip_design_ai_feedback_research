module tb_REQ_ACKNOWLEDGMENT_GENERATION;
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

    // Task to wait for ack to settle after a request
    task wait_for_ack_settle;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to issue a write request and check direct ack
    task check_direct_write_ack;
        input [127:0] wdata;
        input [15:0] be;
        input [31:0] addr;
        begin
            // Issue write request
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = wdata;
            i_be = be;
            i_addr = addr;
            
            // Wait for DUT to sample request
            wait_for_ack_settle;
            
            // Assert bus acceptance
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            
            // Check ack is asserted
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write ack not asserted");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write ack not deasserted");
            end
        end
    endtask

    // Task to issue a read request and check ack on data valid
    task check_read_data_valid_ack;
        input [31:0] addr;
        input [127:0] rdata;
        begin
            // Issue read request
            @(negedge i_clk);
            i_req = 1;
            i_write = 0;
            i_addr = addr;
            
            // Wait for request to be sampled
            wait_for_ack_settle;
            i_req = 0;
            
            // Simulate bus accepting the read
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            
            // Provide read data
            @(negedge i_clk);
            i_rdata = rdata;
            i_rdata_valid = 1;
            
            // Wait for DUT to process read data and generate ack
            wait_for_ack_settle;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read data valid ack not asserted");
            end
            
            // Clear read data valid
            @(negedge i_clk);
            i_rdata_valid = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read ack not deasserted");
            end
        end
    endtask

    // Task to fill buffer with writes and check owed ack behavior
    task check_owed_ack_pop;
        begin
            // Fill buffer with two writes
            check_direct_write_ack(128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h00FF, 32'h0000_3000);
            check_direct_write_ack(128'h5555_5555_6666_6666_7777_7777_8888_8888, 16'hFF00, 32'h0000_4000);
            
            // Third write - buffer full, ack should be delayed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC;
            i_be = 16'h0F0F;
            i_addr = 32'h0000_5000;
            
            wait_for_ack_settle;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed when buffer full");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop first entry - should assert owed ack
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack not asserted after pop");
            end
            
            // Pop second entry - ack should deassert
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all pops");
            end
        end
    endtask

    // Test control
    initial begin
        // Reset state
        @(posedge i_clk);
        i_req = 0;
        i_write = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        
        // Test 1: ack_direct_write
        check_direct_write_ack(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'hFFFF, 32'h0000_1000);
        
        // Test 2: ack_read_data_valid
        check_read_data_valid_ack(32'h0000_2000, 128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210);
        
        // Test 3: ack_owed_pop
        check_owed_ack_pop;
        
        // Test 4: Edge case - ack_owed_pop with read request interleaved
        begin
            // Fill buffer with two writes
            check_direct_write_ack(128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'hFFFF, 32'h0000_6000);
            check_direct_write_ack(128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, 16'hAAAA, 32'h0000_7000);
            
            // Third write - buffer full, ack owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
            i_be = 16'h5555;
            i_addr = 32'h0000_8000;
            
            wait_for_ack_settle;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed in interleaved test");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop one entry - should assert owed ack
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack not asserted after pop in interleaved test");
            end
            
            // Issue a read request while ack is still owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_9000;
            wait_for_ack_settle;
            i_req = 0;
            
            // Accept read on bus
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            
            // Provide read data
            @(negedge i_clk);
            i_rdata = 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F;
            i_rdata_valid = 1;
            wait_for_ack_settle;
            wait_for_ack_settle;
            i_rdata_valid = 0;
            
            // Check ack still asserted (read ack should be generated)
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read ack not asserted in interleaved test");
            end
            
            // Pop remaining entry
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all operations in interleaved test");
            end
        end
        
        // Test 5: Multiple owed acks with multiple pops
        begin
            // Fill buffer with two writes
            check_direct_write_ack(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF, 32'h0000_A000);
            check_direct_write_ack(128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'hFFFF, 32'h0000_B000);
            
            // Third write - buffer full, ack owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_C000;
            
            wait_for_ack_settle;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed in multi-owed test");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop first entry - should assert ack
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] First owed ack not asserted in multi-owed test");
            end
            
            // Pop second entry - ack should still be asserted (second owed ack)
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second owed ack not asserted in multi-owed test");
            end
            
            // Pop third entry - ack should deassert
            @(negedge i_clk);
            i_accepted = 1;
            wait_for_ack_settle;
            i_accepted = 0;
            wait_for_ack_settle;
            
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all pops in multi-owed test");
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        $finish;
    end

endmodule

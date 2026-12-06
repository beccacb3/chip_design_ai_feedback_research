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

    // Test control
    initial begin
        // Reset state
        @(posedge i_clk);
        i_req = 0;
        i_write = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        
        // Test 1: ack_direct_write - Write request accepted directly (buffer empty)
        begin
            // Drive write request
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_1000;
            
            // Wait for ack
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write ack not asserted");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write ack not deasserted");
            end
        end
        
        // Test 2: ack_read_data_valid - Read request ack when data becomes valid
        begin
            // Issue read request
            @(negedge i_clk);
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_2000;
            
            // Wait for request to be accepted
            @(posedge i_clk);
            @(negedge i_clk);
            i_req = 0;
            
            // Simulate bus accepting the read
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Provide read data
            @(negedge i_clk);
            i_rdata = 128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210;
            i_rdata_valid = 1;
            
            // Check ack
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read data valid ack not asserted");
            end
            
            // Clear read data valid
            @(negedge i_clk);
            i_rdata_valid = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read ack not deasserted");
            end
        end
        
        // Test 3: ack_owed_pop - Acknowledgment owed when buffer full, satisfied by pop
        begin
            // Fill buffer with two write requests
            // First write
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1111_1111_2222_2222_3333_3333_4444_4444;
            i_be = 16'h00FF;
            i_addr = 32'h0000_3000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] First write ack not asserted");
            end
            
            // Second write (buffer now has 1 entry)
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h5555_5555_6666_6666_7777_7777_8888_8888;
            i_be = 16'hFF00;
            i_addr = 32'h0000_4000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second write ack not asserted");
            end
            
            // Third write - buffer should be full, ack should be delayed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC;
            i_be = 16'h0F0F;
            i_addr = 32'h0000_5000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed when buffer full");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Now pop entries from buffer by accepting them on the bus
            // First pop
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check that ack is now asserted (owed ack satisfied by pop)
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack not asserted after pop");
            end
            
            // Second pop
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check ack deasserted after second pop
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all pops");
            end
        end
        
        // Test 4: Edge case - ack_owed_pop with read request interleaved
        begin
            // Fill buffer with one write
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_6000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Write ack not asserted in interleaved test");
            end
            
            // Second write to fill buffer
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
            i_be = 16'hAAAA;
            i_addr = 32'h0000_7000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second write ack not asserted in interleaved test");
            end
            
            // Third write - buffer full, ack owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
            i_be = 16'h5555;
            i_addr = 32'h0000_8000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed in interleaved test");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop one entry
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check ack asserted (owed ack)
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack not asserted after pop in interleaved test");
            end
            
            // Now issue a read request while ack is still owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_9000;
            @(posedge i_clk);
            @(negedge i_clk);
            i_req = 0;
            
            // Accept read on bus
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Provide read data
            @(negedge i_clk);
            i_rdata = 128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F;
            i_rdata_valid = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_rdata_valid = 0;
            
            // Check ack still asserted (read ack should be generated)
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read ack not asserted in interleaved test");
            end
            
            // Pop remaining entry
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            
            // Check ack deasserted
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all operations in interleaved test");
            end
        end
        
        // Test 5: Multiple owed acks with multiple pops
        begin
            // Fill buffer with two writes
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_A000;
            @(posedge i_clk);
            @(negedge i_clk);
            
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_B000;
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Third write - buffer full, ack owed
            @(negedge i_clk);
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_C000;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Third write ack should be delayed in multi-owed test");
            end
            
            // Clear request
            @(negedge i_clk);
            i_req = 0;
            
            // Pop first entry - should assert ack
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] First owed ack not asserted in multi-owed test");
            end
            
            // Pop second entry - ack should still be asserted (second owed ack)
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Second owed ack not asserted in multi-owed test");
            end
            
            // Pop third entry - ack should deassert
            @(negedge i_clk);
            i_accepted = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_accepted = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Ack not deasserted after all pops in multi-owed test");
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        $finish;
    end

endmodule

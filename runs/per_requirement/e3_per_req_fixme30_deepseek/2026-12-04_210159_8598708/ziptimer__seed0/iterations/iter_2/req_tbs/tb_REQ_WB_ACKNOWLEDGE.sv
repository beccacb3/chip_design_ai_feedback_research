`timescale 1ns/1ps

module tb_REQ_WB_ACKNOWLEDGE;
    parameter BW = 32;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack, o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Task to perform a Wishbone write and check ack
    task wb_write(input [BW-1:0] data);
        begin
            // Drive signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for DUT to process (posedge) and ack to settle (negedge)
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack is asserted
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle following valid bus cycle");
            end
            
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for ack to deassert
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not deasserted after transaction");
            end
        end
    endtask
    
    // Task to perform a Wishbone read and check ack
    task wb_read();
        begin
            // Drive signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to process (posedge) and ack to settle (negedge)
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack is asserted
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on clock cycle following valid bus cycle");
            end
            
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // Wait for ack to deassert
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not deasserted after transaction");
            end
        end
    endtask
    
    // Task to check no ack when no strobe
    task check_no_ack_no_strobe();
        begin
            // Drive cyc without strobe
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 0;
            
            // Wait for DUT to process
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without strobe");
            end
            
            // Deassert cyc
            i_wb_cyc = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task to check no ack when cyc is low
    task check_no_ack_no_cyc();
        begin
            // Drive strobe without cyc
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to process
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cyc");
            end
            
            // Deassert strobe
            i_wb_stb = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset the DUT
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: ack_cycle_strobe - Write operation
        $display("Test: Write operation ack");
        wb_write(32'h00000010);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Test: Read operation ack");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe, no ack
        $display("Test: No ack without strobe");
        check_no_ack_no_strobe();
        
        // Test 4: no_ack_no_cyc - No cyc, no ack
        $display("Test: No ack without cyc");
        check_no_ack_no_cyc();
        
        // Test 5: Multiple consecutive transactions
        $display("Test: Multiple consecutive transactions");
        wb_write(32'h00000020);
        wb_read();
        wb_write(32'h00000030);
        wb_read();
        
        // Test 6: Back-to-back transactions
        $display("Test: Back-to-back transactions");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000040;
        
        // First transaction ack
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] First transaction ack not asserted");
        end
        
        // Start second transaction immediately (keep signals asserted)
        i_wb_data = 32'h00000050;
        
        // Second transaction ack
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Second transaction ack not asserted");
        end
        
        // Deassert signals
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after back-to-back transactions");
        end
        
        // Test 7: Verify ack for read after write
        $display("Test: Read after write");
        wb_write(32'h00000060);
        wb_read();
        
        // Test 8: Verify no ack when only cyc is asserted (no strobe)
        $display("Test: No ack with cyc but no strobe");
        check_no_ack_no_strobe();
        
        // Test 9: Verify ack with write enable and strobe
        $display("Test: Write with strobe and write enable");
        wb_write(32'h00000070);
        
        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Test timeout");
    end

endmodule

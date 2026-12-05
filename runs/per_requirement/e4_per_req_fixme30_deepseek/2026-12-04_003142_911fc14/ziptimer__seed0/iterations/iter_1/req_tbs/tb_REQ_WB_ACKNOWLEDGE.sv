`timescale 1ns/1ps

module tb_REQ_WB_ACKNOWLEDGE;
    parameter BW = 32;
    
    // DUT signals
    logic i_clk = 0;
    logic i_rst = 1;
    logic i_ce = 0;
    logic i_wb_cyc = 0;
    logic i_wb_stb = 0;
    logic i_wb_we = 0;
    logic [BW-1:0] i_wb_data = 0;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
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
            // Present bus signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for DUT to sample and update ack
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack at next posedge (after DUT output settles)
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle after valid bus cycle");
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read and check ack
    task wb_read();
        begin
            // Present bus signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to sample and update ack
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack at next posedge (after DUT output settles)
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on clock cycle after valid bus cycle");
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check no ack when no strobe
    task check_no_ack_no_strobe();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h00000010;
            
            // Wait for DUT to sample
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without strobe");
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to check no ack when no cycle
    task check_no_ack_no_cycle();
        begin
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000020;
            
            // Wait for DUT to sample
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cycle");
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to check ack deassertion after bus cycle ends
    task check_ack_deassertion();
        begin
            // Perform write
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000030;
            
            // Wait for ack
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted");
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for ack to deassert
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after bus cycle ends");
            end
        end
    endtask
    
    // Task to check ack for consecutive transactions
    task check_consecutive_acks();
        begin
            // First write
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000040;
            
            // Wait for first ack
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] First write ack not asserted");
            end
            
            // Second write immediately (keep bus active)
            @(negedge i_clk);
            i_wb_data = 32'h00000050;
            
            // Wait for second ack
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Second write ack not asserted");
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Initial reset sequence
    initial begin
        // Apply reset
        i_rst = 1;
        repeat (3) @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
        @(negedge i_clk);
        
        // Test 1: ack_cycle_strobe - Write operation
        $display("Testing write ack with cycle and strobe...");
        wb_write(32'h00000001);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Testing read ack with cycle and strobe...");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe
        $display("Testing no ack without strobe...");
        check_no_ack_no_strobe();
        
        // Test 4: no_ack_no_cycle - No cycle
        $display("Testing no ack without cycle...");
        check_no_ack_no_cycle();
        
        // Test 5: Ack deassertion after bus cycle
        $display("Testing ack deassertion...");
        check_ack_deassertion();
        
        // Test 6: Consecutive transactions
        $display("Testing consecutive acks...");
        check_consecutive_acks();
        
        // Test 7: Verify stall is always 0
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Stall signal should always be 0");
        end
        
        // Test 8: Verify ack is 0 after reset
        i_rst = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack should be 0 after reset");
        end
        i_rst = 0;
        
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end
    
endmodule

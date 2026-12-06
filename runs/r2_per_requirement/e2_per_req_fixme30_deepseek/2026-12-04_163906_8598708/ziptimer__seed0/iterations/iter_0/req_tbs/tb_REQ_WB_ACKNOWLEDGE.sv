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
    
    // Testbench control
    int error_count = 0;
    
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
    
    // Task to perform a Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            // Check ack asserted on this clock cycle
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle following valid bus cycle");
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read
    task wb_read();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            // Check ack asserted on this clock cycle
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on clock cycle following valid bus cycle");
            end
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
            i_wb_we = 0;
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without strobe");
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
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
        $display("Testing write acknowledge...");
        wb_write(32'h00000010);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Testing read acknowledge...");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe, no ack
        $display("Testing no ack without strobe...");
        check_no_ack_no_strobe();
        
        // Test 4: Verify ack is deasserted after bus cycle completes
        @(negedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after bus cycle completion");
        end
        
        // Test 5: Verify stall is always 0
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Stall signal should always be 0");
        end
        
        // Test 6: Multiple consecutive writes
        $display("Testing consecutive writes...");
        wb_write(32'h00000020);
        wb_write(32'h00000030);
        
        // Test 7: Write with cyc=0, stb=1 (should not generate ack)
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000040;
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cyc signal");
        end
        @(negedge i_clk);
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Test 8: Read with cyc=0, stb=1 (should not generate ack)
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cyc signal for read");
        end
        @(negedge i_clk);
        i_wb_stb = 0;
        
        // Test 9: Verify ack timing - should be exactly one cycle after strobe
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000050;
        @(posedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not asserted on first clock after strobe");
        end
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack should only be asserted for one clock cycle");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Test 10: Verify ack for read is also single cycle
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on first clock after strobe");
        end
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack should only be asserted for one clock cycle");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        
        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Testbench timeout");
    end

endmodule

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
    
    // Test control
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
            // Check ack asserted on next clock cycle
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
            // Check ack asserted on next clock cycle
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
        $display("Test: Write operation ack");
        wb_write(32'h00000010);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Test: Read operation ack");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe, no ack
        $display("Test: No ack without strobe");
        check_no_ack_no_strobe();
        
        // Test 4: Verify ack is deasserted after transaction
        @(negedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after transaction");
        end
        
        // Test 5: Multiple consecutive transactions
        $display("Test: Multiple consecutive transactions");
        wb_write(32'h00000020);
        wb_read();
        wb_write(32'h00000030);
        wb_read();
        
        // Test 6: Verify no ack when cyc is low
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cyc");
        end
        @(negedge i_clk);
        i_wb_stb = 0;
        
        // Test 7: Verify ack timing with back-to-back transactions
        $display("Test: Back-to-back transactions");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000040;
        @(posedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] First transaction ack not asserted");
        end
        // Start second transaction immediately
        @(negedge i_clk);
        i_wb_data = 32'h00000050;
        @(posedge i_clk);
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Second transaction ack not asserted");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        
        // Test 8: Verify ack for read after write
        $display("Test: Read after write");
        wb_write(32'h00000060);
        wb_read();
        
        // Test 9: Verify no ack when only cyc is asserted
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted with cyc but no strobe");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        
        // Test 10: Verify ack with write enable and strobe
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

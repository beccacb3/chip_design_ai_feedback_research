`timescale 1ns/1ps

module tb_REQ_RESET;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = 2;
    
    // DUT signals
    reg wr_clk, wr_reset_n, wr_en, rd_clk, rd_reset_n, rd_en;
    reg [W-1:0] wr_data;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        rd_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    initial begin
        forever #7 rd_clk = ~rd_clk;
    end
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );
    
    // Test variables
    integer errors;
    reg [W-1:0] expected_data;
    reg [AW:0] expected_count;
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to check reset state (only full/empty are guaranteed reset flags)
    task check_reset_state;
        input string reset_type;
        begin
            // Check flags after reset
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: full not deasserted after reset", reset_type);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: empty not asserted after reset", reset_type);
            end
            // afull/aempty are threshold-based, not guaranteed reset flags
            // Only check them if they should be in a specific state based on EMPTY_DP/FULL_DP
            if (EMPTY_DP == 0) begin
                // With EMPTY_DP=0, aempty should be asserted when FIFO is empty
                if (aempty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_RESET] %s: aempty not asserted when FIFO empty", reset_type);
                end
            end
            if (FULL_DP == DP) begin
                // With FULL_DP=DP, afull should be deasserted when FIFO not full
                if (afull !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_RESET] %s: afull not deasserted when FIFO not full", reset_type);
                end
            end
        end
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
        end
    endtask
    
    // Task to read data
    task read_data;
        output [W-1:0] data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            data = rd_data;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        errors = 0;
        expected_count = 0;
        
        // Apply both resets
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Testing write reset...");
        wr_reset_n = 0;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check reset state
        check_reset_state("write_reset");
        
        // Try to write after write reset
        write_data(8'hA5);
        expected_count = 1;
        
        // Verify write worked
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset: FIFO should not be empty after write");
        end
        
        // Read back the data
        expected_data = 8'hA5;
        read_data(expected_data);
        if (expected_data !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset: Read data mismatch, expected %h got %h", 8'hA5, expected_data);
        end
        expected_count = 0;
        
        // Test 2: Read reset only
        $display("Testing read reset...");
        wr_reset_n = 1;
        rd_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check reset state
        check_reset_state("read_reset");
        
        // Write some data
        write_data(8'h3C);
        expected_count = 1;
        
        // Try to read after read reset
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        
        // Verify read didn't corrupt data
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset: FIFO should not be empty after write");
        end
        
        // Read the data
        read_data(expected_data);
        if (expected_data !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset: Read data mismatch, expected %h got %h", 8'h3C, expected_data);
        end
        expected_count = 0;
        
        // Test 3: Both resets released
        $display("Testing both resets released...");
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check reset state
        check_reset_state("both_released");
        
        // Test full FIFO operation after both resets
        // Write until full
        expected_count = 0;
        while (!full) begin
            write_data(expected_count[W-1:0]);
            expected_count = expected_count + 1;
        end
        
        // Verify full flag
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] both_released: FIFO should be full");
        end
        
        // Read all data back
        expected_count = 0;
        while (!empty) begin
            read_data(expected_data);
            if (expected_data !== expected_count[W-1:0]) begin
                $fatal(1, "FAIL: [REQ_RESET] both_released: Data mismatch at count %0d, expected %h got %h", 
                       expected_count, expected_count[W-1:0], expected_data);
            end
            expected_count = expected_count + 1;
        end
        
        // Verify empty flag
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] both_released: FIFO should be empty after reading all data");
        end
        
        // Test reset during operation
        $display("Testing reset during operation...");
        // Write some data
        write_data(8'hDE);
        write_data(8'hAD);
        expected_count = 2;
        
        // Apply write reset
        wr_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Check write domain reset
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset_during_op: full not deasserted");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset_during_op: afull not deasserted");
        end
        
        // Release write reset
        wr_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        
        // Verify write domain works after reset
        write_data(8'h01);
        expected_count = 1;
        
        // Apply read reset
        rd_reset_n = 0;
        repeat (4) @(posedge rd_clk);
        repeat (4) @(posedge wr_clk);
        
        // Check read domain reset
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset_during_op: empty not asserted");
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset_during_op: aempty not asserted");
        end
        
        // Release read reset
        rd_reset_n = 1;
        repeat (4) @(posedge rd_clk);
        
        // Verify read domain works after reset
        read_data(expected_data);
        if (expected_data !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset_during_op: Read data mismatch, expected %h got %h", 8'h01, expected_data);
        end
        
        // Final check - both resets together
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Release both
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);
        
        // Final state check
        check_reset_state("final_both_released");
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Test timeout");
    end
    
endmodule

`timescale 1ns/1ps

module tb_REQ_RESET;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;
    
    // DUT signals
    reg wr_clk, wr_reset_n, wr_en, rd_clk, rd_reset_n, rd_en;
    reg [W-1:0] wr_data;
    wire [W-1:0] rd_data;
    wire full, empty, afull, aempty;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        rd_clk = 0;
    end
    
    always #5 wr_clk = ~wr_clk;  // 100MHz write clock
    always #7 rd_clk = ~rd_clk;  // ~71MHz read clock
    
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
    
    // Task to check write domain reset state
    task check_write_reset_state;
        input string reset_type;
        begin
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: full not deasserted after reset", reset_type);
            end
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: afull not deasserted after reset", reset_type);
            end
        end
    endtask
    
    // Task to check read domain reset state
    task check_read_reset_state;
        input string reset_type;
        begin
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: empty not asserted after reset", reset_type);
            end
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: aempty not asserted after reset", reset_type);
            end
        end
    endtask
    
    // Task to check full reset state (both domains)
    task check_full_reset_state;
        input string reset_type;
        begin
            check_write_reset_state(reset_type);
            check_read_reset_state(reset_type);
        end
    endtask
    
    // Task to write data
    task write_data;
        input [W-1:0] data;
        begin
            @(negedge wr_clk);
            wr_en = 1'b1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 1'b0;
            wr_data = 0;
        end
    endtask
    
    // Task to read data and verify
    task read_data;
        input [W-1:0] expected;
        begin
            @(negedge rd_clk);
            rd_en = 1'b1;
            @(posedge rd_clk);
            #1;
            rd_en = 1'b0;
            if (rd_data !== expected) begin
                $fatal(1, "FAIL: [REQ_RESET] Read data mismatch. Expected %0d, got %0d", expected, rd_data);
            end
        end
    endtask
    
    // Task to wait for reset release synchronization
    task wait_for_reset_release;
        begin
            repeat (10) @(posedge wr_clk);
            repeat (10) @(posedge rd_clk);
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 0;
        
        // Apply both resets
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Test 1: Write reset active, read reset released
        rd_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check write domain reset state only (read domain may not be fully synced)
        check_write_reset_state("write_reset_active");
        
        // Attempt write while write reset is active - should be ignored
        write_data(8'hA5);
        
        // Verify write was ignored (empty should still be asserted)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset_active: write succeeded while reset active");
        end
        
        // Release write reset
        wr_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check full reset state after both resets released
        check_full_reset_state("write_reset_released");
        
        // Now write should work
        write_data(8'hA5);
        
        // Verify write worked
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset_released: empty not deasserted after write");
        end
        
        // Read back the data
        read_data(8'hA5);
        
        // Test 2: Read reset active, write reset released
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wait_for_reset_release;
        
        wr_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check read domain reset state only (write domain may not be fully synced)
        check_read_reset_state("read_reset_active");
        
        // Attempt read while read reset is active - should be ignored
        rd_en = 1'b1;
        @(posedge rd_clk);
        #1;
        rd_en = 1'b0;
        
        // Verify read was ignored (empty should still be asserted)
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset_active: read succeeded while reset active");
        end
        
        // Release read reset
        rd_reset_n = 1'b1;
        wait_for_reset_release;
        
        // Check full reset state after both resets released
        check_full_reset_state("read_reset_released");
        
        // Test 3: Both resets released
        // Write and read to verify functionality
        write_data(8'h3C);
        read_data(8'h3C);
        
        // Write multiple items to test full behavior
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
        // FIFO should be full now (depth 4)
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] both_released: full not asserted after filling FIFO");
        end
        
        // Read all items back
        read_data(8'h11);
        read_data(8'h22);
        read_data(8'h33);
        read_data(8'h44);
        
        // FIFO should be empty again
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] both_released: empty not asserted after reading all data");
        end
        
        // Test reset re-initialization
        // Write some data, then reset both domains
        write_data(8'h5A);
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wait_for_reset_release;
        
        // Check full reset state
        check_full_reset_state("reset_reinit");
        
        // Release resets and verify clean state
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        wait_for_reset_release;
        
        check_full_reset_state("reset_reinit_released");
        
        // Final check - write and read after re-reset
        write_data(8'hDE);
        read_data(8'hDE);
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout");
    end
    
endmodule

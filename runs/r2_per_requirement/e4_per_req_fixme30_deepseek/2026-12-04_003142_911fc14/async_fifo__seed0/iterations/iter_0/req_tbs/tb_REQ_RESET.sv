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
    
    // Testbench control
    integer errors = 0;
    
    // Task to check reset state
    task check_reset_state;
        input string reset_type;
        begin
            // Check full/empty flags
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: full not deasserted after reset", reset_type);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: empty not asserted after reset", reset_type);
            end
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: afull not deasserted after reset", reset_type);
            end
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: aempty not asserted after reset", reset_type);
            end
            
            // Check that FIFO is empty by attempting a read
            rd_en = 1'b1;
            @(posedge rd_clk);
            #1;
            rd_en = 1'b0;
            // No data should be read, rd_data should be X or unchanged
            // We just verify empty remains asserted
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s: empty deasserted after read attempt on empty FIFO", reset_type);
            end
        end
    endtask
    
    // Task to write data and verify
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
        
        // Test 1: Write reset only (read reset released)
        rd_reset_n = 1'b1;
        repeat (3) @(posedge rd_clk);
        repeat (3) @(posedge wr_clk);
        
        // Check write domain reset state
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset: full not deasserted");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset: afull not deasserted");
        end
        
        // Try to write - should work since write reset is released
        write_data(8'hA5);
        
        // Verify write worked
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] write_reset: empty not deasserted after write");
        end
        
        // Read back the data
        read_data(8'hA5);
        
        // Test 2: Read reset only (write reset released)
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b0;
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        
        // Check read domain reset state
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset: empty not asserted");
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset: aempty not asserted");
        end
        
        // Try to read - should not work since read reset is active
        rd_en = 1'b1;
        @(posedge rd_clk);
        #1;
        rd_en = 1'b0;
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] read_reset: empty deasserted after read attempt during reset");
        end
        
        // Test 3: Both resets released
        rd_reset_n = 1'b1;
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        
        // Check both domains are operational
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] both_released: empty not asserted after both resets released");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] both_released: full not deasserted after both resets released");
        end
        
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
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state again
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_reinit: empty not asserted after re-reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_reinit: full not deasserted after re-reset");
        end
        
        // Release resets and verify clean state
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_reinit: empty not asserted after releasing resets");
        end
        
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

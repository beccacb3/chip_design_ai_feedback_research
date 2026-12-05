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
    reg wr_clk, wr_reset_n, wr_en;
    reg [W-1:0] wr_data;
    reg rd_clk, rd_reset_n, rd_en;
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
    
    // Testbench control
    initial begin
        // Initialize inputs
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to stabilize
        @(posedge wr_clk);
        @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Test 1: Write reset only");
        wr_reset_n = 0;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check flags after write reset
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after write reset");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after write reset");
        
        // Try writing while write reset is active
        wr_en = 1;
        wr_data = 8'hAA;
        @(posedge wr_clk);
        #1;
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] write accepted during write reset");
        wr_en = 0;
        
        // Test 2: Read reset only
        $display("Test 2: Read reset only");
        wr_reset_n = 1;
        rd_reset_n = 0;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check flags after read reset
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after read reset");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after read reset");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset");
        
        // Try reading while read reset is active
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] read accepted during read reset");
        rd_en = 0;
        
        // Test 3: Both resets released
        $display("Test 3: Both resets released");
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check flags after both resets released
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after both resets released");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after both resets released");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after both resets released");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after both resets released");
        
        // Verify FIFO is functional after reset release
        // Write one entry
        wr_en = 1;
        wr_data = 8'h55;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        
        // Check empty deasserted after write
        if (empty !== 0) $fatal(1, "FAIL: [REQ_RESET] empty not deasserted after write post-reset");
        
        // Read it back
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        
        // Check data
        if (rd_data !== 8'h55) $fatal(1, "FAIL: [REQ_RESET] data mismatch after reset release");
        
        // Check empty reasserted after read
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not reasserted after read post-reset");
        
        // Test 4: Reset during operation
        $display("Test 4: Reset during operation");
        // Fill FIFO partially
        wr_en = 1;
        for (int i = 0; i < 2; i++) begin
            wr_data = i;
            @(posedge wr_clk);
            #1;
        end
        wr_en = 0;
        
        // Assert write reset
        wr_reset_n = 0;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check flags after write reset during operation
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset during operation");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after write reset during operation");
        
        // Release write reset
        wr_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check empty state after write reset release
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset release");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after write reset release");
        
        // Test 5: Read reset during operation
        $display("Test 5: Read reset during operation");
        // Write one entry
        wr_en = 1;
        wr_data = 8'hA5;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        
        // Assert read reset
        rd_reset_n = 0;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check flags after read reset during operation
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset during operation");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset during operation");
        
        // Release read reset
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check empty state after read reset release
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset release");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset release");
        
        // Test 6: Both resets asserted simultaneously
        $display("Test 6: Both resets asserted simultaneously");
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Check flags with both resets asserted
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted with both resets asserted");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted with both resets asserted");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted with both resets asserted");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted with both resets asserted");
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
        
        // Final check after all resets
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after final reset release");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after final reset release");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after final reset release");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after final reset release");
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
endmodule

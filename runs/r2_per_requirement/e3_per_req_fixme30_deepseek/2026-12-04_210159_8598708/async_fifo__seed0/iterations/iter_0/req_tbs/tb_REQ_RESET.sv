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
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        rd_clk = 0;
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
    
    // Test control
    initial begin
        integer i;
        
        // Initialize inputs
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to start
        @(posedge wr_clk);
        @(posedge rd_clk);
        
        // Test 1: Write reset only
        $display("Test 1: Write reset only");
        wr_reset_n = 0;
        rd_reset_n = 1;
        
        // Wait a few cycles
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after write reset");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after write reset");
        
        // Try writing while in reset
        wr_en = 1;
        wr_data = 8'hAA;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Check still empty after write attempt during reset
        @(posedge rd_clk);
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] write occurred during write reset");
        
        // Test 2: Read reset only
        $display("Test 2: Read reset only");
        wr_reset_n = 1;
        rd_reset_n = 0;
        
        // Wait a few cycles
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after read reset");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after read reset");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after read reset");
        
        // Try reading while in reset
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check still empty after read attempt during reset
        @(posedge rd_clk);
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] read occurred during read reset");
        
        // Test 3: Both resets released
        $display("Test 3: Both resets released");
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Wait for synchronization
        repeat (10) @(posedge wr_clk);
        repeat (10) @(posedge rd_clk);
        
        // Check initial state after reset release
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after reset release");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after reset release");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after reset release");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after reset release");
        
        // Write one entry
        wr_en = 1;
        wr_data = 8'h55;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Wait for synchronization
        repeat (5) @(posedge rd_clk);
        
        // Check FIFO is not empty after write
        if (empty !== 0) $fatal(1, "FAIL: [REQ_RESET] FIFO still empty after write post-reset");
        
        // Read the entry
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Check data
        if (rd_data !== 8'h55) $fatal(1, "FAIL: [REQ_RESET] Read data mismatch after reset release");
        
        // Wait for synchronization
        repeat (5) @(posedge wr_clk);
        
        // Check FIFO is empty again
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read post-reset");
        
        // Test 4: Reset during operation
        $display("Test 4: Reset during operation");
        
        // Fill FIFO with some data
        for (i = 0; i < 3; i = i + 1) begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = i;
            @(posedge wr_clk);
            wr_en = 0;
        end
        
        // Wait for synchronization
        repeat (5) @(posedge rd_clk);
        
        // Check FIFO has data
        if (empty !== 0) $fatal(1, "FAIL: [REQ_RESET] FIFO empty after writes");
        
        // Assert write reset
        wr_reset_n = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after write reset during operation");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after write reset during operation");
        
        // Release write reset
        wr_reset_n = 1;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check FIFO is empty after reset
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after write reset during operation");
        
        // Test 5: Read reset during operation
        $display("Test 5: Read reset during operation");
        
        // Write some data
        for (i = 0; i < 2; i = i + 1) begin
            @(posedge wr_clk);
            wr_en = 1;
            wr_data = 8'h10 + i;
            @(posedge wr_clk);
            wr_en = 0;
        end
        
        // Wait for synchronization
        repeat (5) @(posedge rd_clk);
        
        // Assert read reset
        rd_reset_n = 0;
        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);
        
        // Check reset state
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after read reset during operation");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after read reset during operation");
        
        // Release read reset
        rd_reset_n = 1;
        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);
        
        // Check FIFO is empty after read reset
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] FIFO not empty after read reset during operation");
        
        // Test 6: Both resets asserted simultaneously
        $display("Test 6: Both resets asserted simultaneously");
        wr_reset_n = 0;
        rd_reset_n = 0;
        
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        
        // Check reset state
        if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full not deasserted after both resets");
        if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not asserted after both resets");
        if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull not deasserted after both resets");
        if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not asserted after both resets");
        
        // Release both resets
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        repeat (10) @(posedge wr_clk);
        repeat (10) @(posedge rd_clk);
        
        // Verify normal operation works after both resets
        wr_en = 1;
        wr_data = 8'h77;
        @(posedge wr_clk);
        wr_en = 0;
        
        repeat (5) @(posedge rd_clk);
        
        if (empty !== 0) $fatal(1, "FAIL: [REQ_RESET] FIFO not operational after both resets released");
        
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        if (rd_data !== 8'h77) $fatal(1, "FAIL: [REQ_RESET] Data mismatch after both resets released");
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
endmodule

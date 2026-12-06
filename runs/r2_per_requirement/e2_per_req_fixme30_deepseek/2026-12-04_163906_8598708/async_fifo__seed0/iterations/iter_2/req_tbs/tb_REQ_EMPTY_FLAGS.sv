module tb_REQ_EMPTY_FLAGS;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
    // DUT signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        rd_clk = 0;
        forever #3.5 rd_clk = ~rd_clk;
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
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Release resets
        @(posedge wr_clk);
        #1;
        wr_reset_n = 1;
        @(posedge rd_clk);
        #1;
        rd_reset_n = 1;
        
        // Wait for reset to propagate and synchronization to settle
        // Need enough time for write pointer to sync to read domain
        repeat (50) @(posedge wr_clk);
        repeat (50) @(posedge rd_clk);
        
        // Test 1: empty_asserted - FIFO should be empty after reset
        check_empty_asserted();
        
        // Test 2: Write one element, check empty deasserted
        write_data(8'hAA);
        check_empty_deasserted();
        
        // Test 3: Write more elements to test almost_empty
        write_data(8'hBB);
        write_data(8'hCC);
        
        // Test 4: Read one element, check almost_empty
        read_data();
        check_almost_empty();
        
        // Test 5: Read another element, check not_almost_empty
        read_data();
        check_not_almost_empty();
        
        // Test 6: Read last element, check empty again
        read_data();
        check_empty_asserted();
        
        // Test 7: Write and read to verify almost_empty transitions
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        read_data(); // 2 left
        check_almost_empty();
        read_data(); // 1 left
        check_almost_empty();
        read_data(); // 0 left
        check_empty_asserted();
        
        // Test 8: Verify aempty deasserts when data available
        write_data(8'h44);
        check_not_almost_empty();
        
        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end
    
    // Task: Write data to FIFO
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task: Read data from FIFO
    task read_data();
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
        end
    endtask
    
    // Task: Check empty asserted
    task check_empty_asserted();
        begin
            // Wait for synchronization to settle
            repeat (20) @(posedge rd_clk);
            #1;
            if (empty !== 1'b1)
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted when FIFO is empty");
            // Allow additional time for aempty to propagate through registered logic
            repeat (20) @(posedge rd_clk);
            #1;
            if (aempty !== 1'b1)
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when FIFO is empty");
        end
    endtask
    
    // Task: Check empty deasserted
    task check_empty_deasserted();
        begin
            // Wait for synchronization
            repeat (20) @(posedge rd_clk);
            #1;
            if (empty !== 1'b0)
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted when data is available");
        end
    endtask
    
    // Task: Check almost_empty
    task check_almost_empty();
        begin
            // Wait for synchronization
            repeat (20) @(posedge rd_clk);
            #1;
            if (aempty !== 1'b1)
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when FIFO is almost empty");
        end
    endtask
    
    // Task: Check not_almost_empty
    task check_not_almost_empty();
        begin
            // Wait for synchronization
            repeat (20) @(posedge rd_clk);
            #1;
            if (aempty !== 1'b0)
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not deasserted when FIFO has sufficient data");
        end
    endtask
    
endmodule

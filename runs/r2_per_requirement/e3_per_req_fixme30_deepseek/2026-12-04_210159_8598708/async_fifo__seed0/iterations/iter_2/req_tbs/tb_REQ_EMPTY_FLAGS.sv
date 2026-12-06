module tb_REQ_EMPTY_FLAGS;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
    // Signals
    logic wr_clk = 0;
    logic wr_reset_n = 0;
    logic wr_en = 0;
    logic [W-1:0] wr_data = 0;
    logic full, afull;
    logic rd_clk = 0;
    logic rd_reset_n = 0;
    logic rd_en = 0;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    logic reset_done = 0;
    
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
    
    // Clock generation
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        wr_en = 1;
        wr_data = data;
        wait_wr_clk();
        wr_en = 0;
        #1;
    endtask
    
    // Task to read data
    task read_data;
        rd_en = 1;
        wait_rd_clk();
        rd_en = 0;
        #1;
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string msg);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - empty=%0b expected=%0b", msg, empty, expected);
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty(input expected, input string msg);
        if (aempty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - aempty=%0b expected=%0b", msg, aempty, expected);
        end
    endtask
    
    // Task to wait for synchronization to settle
    task wait_sync_settle;
        repeat(4) begin
            wait_rd_clk();
            wait_wr_clk();
        end
        #10;
    endtask
    
    // Reset sequence
    initial begin
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(5) begin
            wait_wr_clk();
            wait_rd_clk();
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        #1;
        reset_done = 1;
    end
    
    // Main test sequence
    initial begin
        // Wait for reset to complete
        wait (reset_done == 1);
        
        // Wait for pointer synchronization to settle after reset
        wait_sync_settle();
        
        // Test 1: empty_asserted - After reset and sync, FIFO should be empty
        check_empty(1, "empty should be asserted after reset");
        check_aempty(1, "aempty should be asserted after reset");
        
        // Test 2: empty_deasserted - Write one data, empty should deassert
        write_data(8'hAA);
        wait_sync_settle();
        check_empty(0, "empty should deassert after first write");
        check_aempty(1, "aempty should still be asserted with 1 entry");
        
        // Test 3: almost_empty - Write one more, aempty should deassert
        write_data(8'hBB);
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Test 4: Read one data, aempty should assert again
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Test 5: Read last data, empty should assert
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert after reading last entry");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 6: Write and read simultaneously to verify flags update correctly
        // Write 2 entries
        write_data(8'h11);
        write_data(8'h22);
        wait_sync_settle();
        check_empty(0, "empty should deassert after writes");
        check_aempty(0, "aempty should deassert with 2 entries");
        
        // Read 1 entry
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        // Read last entry
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 7: Fill FIFO to verify empty stays deasserted
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        wait_sync_settle();
        check_empty(0, "empty should deassert when FIFO has entries");
        check_aempty(0, "aempty should deassert when FIFO has 4 entries");
        
        // Test 8: Read all entries, verify empty asserts at end
        for (int i = 0; i < DP; i++) begin
            read_data();
            #5;
        end
        wait_sync_settle();
        check_empty(1, "empty should assert after reading all entries");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 9: Verify flags with alternating write/read
        write_data(8'h33);
        #5;
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert after write then read");
        check_aempty(1, "aempty should assert when empty");
        
        // Test 10: Write multiple, read one, verify aempty behavior
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        wait_sync_settle();
        check_empty(0, "empty should deassert with 3 entries");
        check_aempty(0, "aempty should deassert with 3 entries");
        
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 2 entries");
        check_aempty(0, "aempty should remain deasserted with 2 entries");
        
        read_data();
        wait_sync_settle();
        check_empty(0, "empty should remain deasserted with 1 entry");
        check_aempty(1, "aempty should assert with 1 entry");
        
        read_data();
        wait_sync_settle();
        check_empty(1, "empty should assert with 0 entries");
        check_aempty(1, "aempty should assert with 0 entries");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Test timeout");
    end
    
endmodule

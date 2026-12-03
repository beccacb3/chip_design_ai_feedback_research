module tb_REQ_FULL_FLAGS;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;
    
    // Testbench signals
    reg wr_clk = 0;
    reg wr_reset_n = 0;
    reg wr_en = 0;
    reg [W-1:0] wr_data = 0;
    reg rd_clk = 0;
    reg rd_reset_n = 0;
    reg rd_en = 0;
    
    wire full;
    wire afull;
    wire empty;
    wire aempty;
    wire [W-1:0] rd_data;
    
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
    
    // Test control
    integer i;
    reg [W-1:0] temp_data;
    
    // Task to write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask
    
    // Task to wait for full flag
    task wait_for_full;
        begin
            wait(full == 1);
        end
    endtask
    
    // Task to wait for afull flag
    task wait_for_afull;
        begin
            wait(afull == 1);
        end
    endtask
    
    // Task to wait for full deassertion
    task wait_for_full_deassert;
        begin
            wait(full == 0);
        end
    endtask
    
    // Task to wait for afull deassertion
    task wait_for_afull_deassert;
        begin
            wait(afull == 0);
        end
    endtask
    
    // Initial reset
    initial begin
        wr_reset_n = 0;
        rd_reset_n = 0;
        #20;
        wr_reset_n = 1;
        rd_reset_n = 1;
        #20;
    end
    
    // Main test sequence
    initial begin
        // Wait for reset to complete
        #50;
        
        // Test 1: Verify full is deasserted after reset
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 0 after reset");
        
        // Test 2: Verify afull is deasserted after reset
        if (afull !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 0 after reset");
        
        // Test 3: Fill FIFO to almost full (3 entries for DP=4)
        for (i = 0; i < 3; i = i + 1) begin
            temp_data = i[W-1:0];
            write_data(temp_data);
        end
        
        // Wait for afull to assert
        wait_for_afull;
        #10;
        
        // Check afull is asserted
        if (afull !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be asserted with 3 entries");
        
        // Check full is not asserted yet
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should not be asserted with 3 entries");
        
        // Test 4: Write one more entry to fill FIFO
        temp_data = 3;
        write_data(temp_data);
        
        // Wait for full to assert
        wait_for_full;
        #10;
        
        // Check full is asserted
        if (full !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be asserted with 4 entries");
        
        // Check afull is still asserted
        if (afull !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should remain asserted when full");
        
        // Test 5: Attempt write when full - should be ignored
        temp_data = 4;
        write_data(temp_data);
        #10;
        
        // Full should still be asserted
        if (full !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should remain asserted after write attempt when full");
        
        // Test 6: Read one entry to deassert full
        read_data;
        
        // Wait for full to deassert
        wait_for_full_deassert;
        #10;
        
        // Check full is deasserted
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should deassert after read from full FIFO");
        
        // Check afull is still asserted (3 entries remain)
        if (afull !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should remain asserted with 3 entries");
        
        // Test 7: Read another entry to deassert afull
        read_data;
        
        // Wait for afull to deassert
        wait_for_afull_deassert;
        #10;
        
        // Check afull is deasserted
        if (afull !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should deassert after read leaving 2 entries");
        
        // Check full is still deasserted
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should remain deasserted with 2 entries");
        
        // Test 8: Fill FIFO again and verify flags
        for (i = 0; i < 2; i = i + 1) begin
            temp_data = i[W-1:0];
            write_data(temp_data);
        end
        
        // Wait for afull to assert again
        wait_for_afull;
        #10;
        
        if (afull !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should assert again with 4 entries");
        
        if (full !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should assert again with 4 entries");
        
        // Test 9: Read all entries and verify flags deassert
        for (i = 0; i < 4; i = i + 1) begin
            read_data;
        end
        
        // Wait for both flags to deassert
        wait_for_full_deassert;
        wait_for_afull_deassert;
        #10;
        
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be deasserted after emptying FIFO");
        
        if (afull !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be deasserted after emptying FIFO");
        
        // Test 10: Verify flags remain correct with alternating writes/reads
        // Write 2 entries
        temp_data = 0;
        write_data(temp_data);
        temp_data = 1;
        write_data(temp_data);
        
        // Read 1 entry
        read_data;
        
        // Write 1 more entry (back to 2 entries)
        temp_data = 2;
        write_data(temp_data);
        
        #10;
        
        // Should not be full or afull
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 0 with 2 entries");
        
        if (afull !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 0 with 2 entries");
        
        // Write 2 more entries to reach 4 (full)
        temp_data = 3;
        write_data(temp_data);
        temp_data = 4;
        write_data(temp_data);
        
        wait_for_full;
        #10;
        
        if (full !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 1 with 4 entries");
        
        if (afull !== 1)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 1 with 4 entries");
        
        // Test 11: Verify flags with reset
        wr_reset_n = 0;
        rd_reset_n = 0;
        #20;
        wr_reset_n = 1;
        rd_reset_n = 1;
        #20;
        
        if (full !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full should be 0 after reset");
        
        if (afull !== 0)
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull should be 0 after reset");
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] Test timeout");
    end
    
endmodule

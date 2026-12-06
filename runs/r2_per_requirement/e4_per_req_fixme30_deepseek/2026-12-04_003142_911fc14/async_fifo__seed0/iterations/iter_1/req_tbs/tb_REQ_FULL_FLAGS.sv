module tb_REQ_FULL_FLAGS;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    
    // DUT signals
    logic wr_clk = 0;
    logic wr_reset_n = 0;
    logic wr_en = 0;
    logic [W-1:0] wr_data = 0;
    logic full;
    logic afull;
    logic rd_clk = 0;
    logic rd_reset_n = 0;
    logic rd_en = 0;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;
    
    // Clock generation
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;
    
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
    integer write_count = 0;
    integer read_count = 0;
    logic [W-1:0] expected_data [0:DP-1];
    integer expected_wr_ptr = 0;
    integer expected_rd_ptr = 0;
    
    // Task to wait for write clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    // Task to wait for read clock edge
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to perform reset
    task do_reset;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
            #1;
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
            if (write_count < DP) begin
                expected_data[expected_wr_ptr] = data;
                expected_wr_ptr = (expected_wr_ptr + 1) % DP;
                write_count++;
            end
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            rd_en = 0;
            if (read_count < write_count) begin
                if (rd_data !== expected_data[expected_rd_ptr]) begin
                    $fatal(1, "FAIL: [REQ_FULL_FLAGS] Data mismatch at read. Expected %0d, got %0d", 
                           expected_data[expected_rd_ptr], rd_data);
                end
                expected_rd_ptr = (expected_rd_ptr + 1) % DP;
                read_count++;
            end
        end
    endtask
    
    // Task to check full flag
    task check_full;
        input logic expected_value;
        input string context;
        begin
            #1;
            if (full !== expected_value) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAGS] full flag mismatch in %s. Expected %0b, got %0b", 
                       context, expected_value, full);
            end
        end
    endtask
    
    // Task to check afull flag
    task check_afull;
        input logic expected_value;
        input string context;
        begin
            #1;
            if (afull !== expected_value) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull flag mismatch in %s. Expected %0b, got %0b", 
                       context, expected_value, afull);
            end
        end
    endtask
    
    // Initial test sequence
    initial begin
        // Reset and initialize
        do_reset();
        
        // Check initial state after reset
        check_full(0, "after reset");
        check_afull(0, "after reset");
        
        // Test 1: Fill FIFO to almost full (DP-1 entries)
        for (int i = 0; i < DP-1; i++) begin
            write_data(i);
        end
        #1;
        
        // Check almost full is asserted when DP-1 entries
        check_afull(1, "after writing DP-1 entries");
        check_full(0, "after writing DP-1 entries");
        
        // Test 2: Write one more to make full
        write_data(DP-1);
        #1;
        
        // Check full is asserted
        check_full(1, "after writing DP entries");
        check_afull(1, "after writing DP entries");
        
        // Test 3: Attempt write when full (should be ignored)
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        
        // Full should remain asserted
        check_full(1, "after attempted write when full");
        check_afull(1, "after attempted write when full");
        
        // Test 4: Read one entry to deassert full
        read_data();
        #1;
        
        // Full should be deasserted, afull should remain asserted
        check_full(0, "after reading one entry from full");
        check_afull(1, "after reading one entry from full");
        
        // Test 5: Read another entry to deassert afull
        read_data();
        #1;
        
        // Both full and afull should be deasserted
        check_full(0, "after reading two entries from full");
        check_afull(0, "after reading two entries from full");
        
        // Test 6: Fill to almost full again
        for (int i = 0; i < DP-2; i++) begin
            write_data(i + 10);
        end
        #1;
        
        // Should be at DP-1 entries (wrote DP, read 2, wrote DP-2 = DP+DP-2-2 = 2*DP-4 = 4 for DP=4)
        // Actually: wrote 4, read 2, wrote 2 = 4 entries - full again
        check_full(1, "after refilling to full");
        check_afull(1, "after refilling to full");
        
        // Test 7: Read all entries to empty
        for (int i = 0; i < DP; i++) begin
            read_data();
        end
        #1;
        
        // Both flags should be deasserted
        check_full(0, "after reading all entries");
        check_afull(0, "after reading all entries");
        
        // Test 8: Write one entry, check afull not asserted
        write_data(8'h55);
        #1;
        
        check_full(0, "after writing one entry");
        check_afull(0, "after writing one entry");
        
        // Test 9: Write DP-1 more entries to reach almost full
        for (int i = 1; i < DP-1; i++) begin
            write_data(i + 20);
        end
        #1;
        
        // Should be at DP-1 entries
        check_full(0, "at DP-1 entries");
        check_afull(1, "at DP-1 entries");
        
        // Test 10: Write one more to reach full
        write_data(8'h66);
        #1;
        
        check_full(1, "at DP entries");
        check_afull(1, "at DP entries");
        
        // Test 11: Read one to deassert full but keep afull
        read_data();
        #1;
        
        check_full(0, "after reading one from full");
        check_afull(1, "after reading one from full");
        
        // Test 12: Read one more to deassert afull
        read_data();
        #1;
        
        check_full(0, "after reading two from full");
        check_afull(0, "after reading two from full");
        
        // Test 13: Verify flags remain correct with no activity
        repeat (5) @(posedge wr_clk);
        #1;
        
        check_full(0, "after idle period");
        check_afull(0, "after idle period");
        
        // Test 14: Fill to full again and verify flags
        for (int i = 0; i < DP; i++) begin
            write_data(i + 30);
        end
        #1;
        
        check_full(1, "after filling to full again");
        check_afull(1, "after filling to full again");
        
        // Test 15: Read all to empty and verify flags deassert
        for (int i = 0; i < DP; i++) begin
            read_data();
        end
        #1;
        
        check_full(0, "after emptying FIFO");
        check_afull(0, "after emptying FIFO");
        
        // Test 16: Verify flags after reset
        do_reset();
        #1;
        
        check_full(0, "after second reset");
        check_afull(0, "after second reset");
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] Testbench timeout");
    end
    
endmodule

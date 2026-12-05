module tb_REQ_CLOCK_DOMAIN_SYNC;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = 2;
    
    // DUT signals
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
    
    // Test control
    integer errors = 0;
    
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
    
    // Task to reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 0;
    endtask
    
    // Task to read data and return the sampled value
    task automatic read_data(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Wait for registered output to settle (RD_FAST=1)
        @(posedge rd_clk);
        @(negedge rd_clk);
        data = rd_data;
    endtask
    
    // Task to wait for synchronization
    task wait_sync(input integer cycles);
        repeat (cycles) @(posedge wr_clk);
        repeat (cycles) @(posedge rd_clk);
    endtask
    
    // Test 1: read_pointer_pending - Read pointer changes, write domain sees pending sync
    task test_read_pointer_pending();
        logic [W-1:0] expected_data;
        logic [W-1:0] read_val;
        
        $display("Testing read_pointer_pending scenario...");
        reset_dut();
        
        // Fill FIFO with 2 entries
        write_data(8'hAA);
        write_data(8'hBB);
        
        // Read one entry - this creates a pending read pointer sync
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] First read mismatch, expected 0xAA got 0x%02h", read_val);
        end
        
        // Wait for synchronization to propagate
        wait_sync(10);
        
        // Verify we can still write (FIFO not full)
        if (full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO incorrectly full after read");
        end
        
        // Write more data to verify write pointer still works
        write_data(8'hCC);
        
        // Read remaining data and verify
        read_data(read_val);
        if (read_val !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xBB got 0x%02h", read_val);
        end
        
        read_data(read_val);
        if (read_val !== 8'hCC) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending read sync, expected 0xCC got 0x%02h", read_val);
        end
        
        $display("  read_pointer_pending test passed");
    endtask
    
    // Test 2: read_pointer_aligned - Read pointer aligned with write domain
    task test_read_pointer_aligned();
        logic [W-1:0] read_val;
        logic [W-1:0] expected_val;
        
        $display("Testing read_pointer_aligned scenario...");
        reset_dut();
        
        // Fill FIFO completely
        for (int i = 0; i < DP; i++) begin
            expected_val = i[W-1:0];
            write_data(expected_val);
        end
        
        // Verify full
        if (!full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not full after filling");
        end
        
        // Read all entries - this aligns read pointer with write pointer
        for (int i = 0; i < DP; i++) begin
            read_data(read_val);
            expected_val = i[W-1:0];
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected %0d got 0x%02h", i, read_val);
            end
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after reading all");
        end
        
        // Write new data to verify pointers are properly aligned
        write_data(8'h55);
        read_data(read_val);
        if (read_val !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after aligned pointers, expected 0x55 got 0x%02h", read_val);
        end
        
        $display("  read_pointer_aligned test passed");
    endtask
    
    // Test 3: write_pointer_pending - Write pointer changes, read domain sees pending sync
    task test_write_pointer_pending();
        logic [W-1:0] read_val;
        
        $display("Testing write_pointer_pending scenario...");
        reset_dut();
        
        // Write one entry - creates pending write pointer sync
        write_data(8'h11);
        
        // Wait for synchronization
        wait_sync(10);
        
        // Read the entry
        read_data(read_val);
        if (read_val !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch after pending write sync, expected 0x11 got 0x%02h", read_val);
        end
        
        // Write more data while read pointer is pending
        write_data(8'h22);
        write_data(8'h33);
        
        // Read and verify
        read_data(read_val);
        if (read_val !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0x22 got 0x%02h", read_val);
        end
        
        read_data(read_val);
        if (read_val !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0x33 got 0x%02h", read_val);
        end
        
        $display("  write_pointer_pending test passed");
    endtask
    
    // Test 4: write_pointer_aligned - Write pointer aligned with read domain
    task test_write_pointer_aligned();
        logic [W-1:0] read_val;
        logic [W-1:0] expected_val;
        
        $display("Testing write_pointer_aligned scenario...");
        reset_dut();
        
        // Write and read to align pointers
        write_data(8'hAA);
        read_data(read_val);
        if (read_val !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected 0xAA got 0x%02h", read_val);
        end
        
        // Wait for synchronization
        wait_sync(10);
        
        // Verify empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after aligned operation");
        end
        
        // Write multiple entries and verify
        for (int i = 0; i < DP; i++) begin
            expected_val = (i + 16'h10);
            write_data(expected_val);
        end
        
        // Read all and verify
        for (int i = 0; i < DP; i++) begin
            read_data(read_val);
            expected_val = (i + 16'h10);
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch, expected %0d got 0x%02h", i + 16'h10, read_val);
            end
        end
        
        $display("  write_pointer_aligned test passed");
    endtask
    
    // Test 5: Stress test - Rapid write/read with synchronization
    task test_stress_sync();
        logic [W-1:0] read_val;
        logic [W-1:0] expected_val;
        
        $display("Testing stress synchronization scenario...");
        reset_dut();
        
        // Perform multiple write/read cycles
        for (int i = 0; i < 20; i++) begin
            expected_val = i[W-1:0];
            write_data(expected_val);
            read_data(read_val);
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Stress test read mismatch, expected %0d got 0x%02h", i, read_val);
            end
        end
        
        // Wait for final synchronization
        wait_sync(20);
        
        // Verify empty
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO not empty after stress test");
        end
        
        $display("  stress synchronization test passed");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // Run all tests
        test_read_pointer_pending();
        test_read_pointer_aligned();
        test_write_pointer_pending();
        test_write_pointer_aligned();
        test_stress_sync();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Test timeout");
    end
    
endmodule

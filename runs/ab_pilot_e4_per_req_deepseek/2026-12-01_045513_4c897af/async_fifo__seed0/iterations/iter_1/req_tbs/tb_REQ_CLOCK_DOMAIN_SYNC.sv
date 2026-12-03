module tb_REQ_CLOCK_DOMAIN_SYNC;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;
    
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
    integer i;
    
    // Task to reset both domains
    task reset_dut();
        begin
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
        end
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task to read data and verify expected value
    task read_and_check(input [W-1:0] expected_data, input string scenario);
        logic [W-1:0] actual_data;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);  // Wait for DUT to update registered output
            @(negedge rd_clk);  // Sample stable output
            rd_en = 0;
            actual_data = rd_data;
            if (actual_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] %s: Expected 0x%02h, got 0x%02h", 
                       scenario, expected_data, actual_data);
            end
        end
    endtask
    
    // Task to read data without checking (for pointer advancement)
    task read_data();
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask
    
    // Scenario: read_pointer_pending - write pointer synchronized to read domain
    task check_read_pointer_pending();
        begin
            // Reset and fill FIFO partially
            reset_dut();
            
            // Write 2 entries
            write_data(8'hAA);
            write_data(8'hBB);
            
            // Wait for synchronization
            repeat (10) @(posedge rd_clk);
            
            // Read 1 entry to advance read pointer
            read_and_check(8'hAA, "read_pointer_pending");
            
            // Wait for write pointer to sync to read domain
            repeat (10) @(posedge rd_clk);
            
            // Verify we can read remaining data correctly
            read_and_check(8'hBB, "read_pointer_pending");
            
            // Verify empty after reading all
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO should be empty");
            end
        end
    endtask
    
    // Scenario: read_pointer_aligned - read pointer synchronized to write domain
    task check_read_pointer_aligned();
        begin
            // Reset and fill FIFO
            reset_dut();
            
            // Write 3 entries
            write_data(8'h11);
            write_data(8'h22);
            write_data(8'h33);
            
            // Read 1 entry
            read_and_check(8'h11, "read_pointer_aligned");
            
            // Wait for read pointer to sync to write domain
            repeat (10) @(posedge wr_clk);
            
            // Write more data - should not overflow
            write_data(8'h44);
            
            // Verify full is not asserted (should have space for 1 more)
            repeat (5) @(posedge wr_clk);
            if (full) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should not be full");
            end
            
            // Read all data and verify
            read_and_check(8'h22, "read_pointer_aligned");
            read_and_check(8'h33, "read_pointer_aligned");
            read_and_check(8'h44, "read_pointer_aligned");
            
            // Verify empty
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be empty after reading all");
            end
        end
    endtask
    
    // Scenario: write_pointer_pending - read pointer synchronized to write domain
    task check_write_pointer_pending();
        begin
            // Reset
            reset_dut();
            
            // Write 1 entry
            write_data(8'h55);
            
            // Read it immediately
            read_and_check(8'h55, "write_pointer_pending");
            
            // Wait for read pointer to sync to write domain
            repeat (10) @(posedge wr_clk);
            
            // Write 3 more entries
            write_data(8'h66);
            write_data(8'h77);
            write_data(8'h88);
            
            // Verify full is not asserted (read pointer should show 1 read)
            repeat (5) @(posedge wr_clk);
            if (full) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should not be full");
            end
            
            // Read all and verify
            read_and_check(8'h66, "write_pointer_pending");
            read_and_check(8'h77, "write_pointer_pending");
            read_and_check(8'h88, "write_pointer_pending");
            
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be empty");
            end
        end
    endtask
    
    // Scenario: write_pointer_aligned - write pointer synchronized to read domain
    task check_write_pointer_aligned();
        begin
            // Reset
            reset_dut();
            
            // Fill FIFO completely
            write_data(8'h01);
            write_data(8'h02);
            write_data(8'h03);
            write_data(8'h04);
            
            // Wait for write pointer to sync to read domain
            repeat (10) @(posedge rd_clk);
            
            // Verify full is asserted
            if (!full) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be full");
            end
            
            // Read 2 entries
            read_and_check(8'h01, "write_pointer_aligned");
            read_and_check(8'h02, "write_pointer_aligned");
            
            // Wait for read pointer to sync to write domain
            repeat (10) @(posedge wr_clk);
            
            // Write 2 more entries
            write_data(8'h05);
            write_data(8'h06);
            
            // Read all and verify
            read_and_check(8'h03, "write_pointer_aligned");
            read_and_check(8'h04, "write_pointer_aligned");
            read_and_check(8'h05, "write_pointer_aligned");
            read_and_check(8'h06, "write_pointer_aligned");
            
            repeat (5) @(posedge rd_clk);
            if (!empty) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be empty");
            end
        end
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // Run all scenarios
        check_read_pointer_pending();
        $display("read_pointer_pending: PASS");
        
        check_read_pointer_aligned();
        $display("read_pointer_aligned: PASS");
        
        check_write_pointer_pending();
        $display("write_pointer_pending: PASS");
        
        check_write_pointer_aligned();
        $display("write_pointer_aligned: PASS");
        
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

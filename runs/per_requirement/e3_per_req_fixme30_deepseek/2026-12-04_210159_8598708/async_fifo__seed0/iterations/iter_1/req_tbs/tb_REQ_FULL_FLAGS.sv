module tb_REQ_FULL_FLAGS;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    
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
    
    // Testbench control
    integer writes_done = 0;
    integer reads_done = 0;
    integer afull_threshold = 0;  // Will be determined empirically
    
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
    
    // Task to wait for clock edge
    task wait_wr_clk;
        @(posedge wr_clk);
        #1;
    endtask
    
    task wait_rd_clk;
        @(posedge rd_clk);
        #1;
    endtask
    
    // Task to perform reset
    task reset_dut;
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(2) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(2) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        #1;
    endtask
    
    // Task to write data
    task write_data(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        writes_done++;
    endtask
    
    // Task to read data
    task read_data;
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        #1;
        rd_en = 0;
        reads_done++;
    endtask
    
    // Task to check full flag
    task check_full(input logic expected, input string scenario);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] full flag mismatch in %s: expected %0d, got %0d", scenario, expected, full);
        end
    endtask
    
    // Task to check afull flag
    task check_afull(input logic expected, input string scenario);
        if (afull !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull flag mismatch in %s: expected %0d, got %0d", scenario, expected, afull);
        end
    endtask
    
    // Task to check both flags
    task check_flags(input logic exp_full, input logic exp_afull, input string scenario);
        check_full(exp_full, scenario);
        check_afull(exp_afull, scenario);
    endtask
    
    // Task to determine afull threshold empirically
    task determine_afull_threshold;
        integer i;
        begin
            // Reset and fill one by one, checking when afull asserts
            reset_dut();
            afull_threshold = 0;
            for (i = 0; i < DP; i++) begin
                write_data(i);
                #1;
                if (afull) begin
                    afull_threshold = i + 1;
                    break;
                end
            end
            // If never asserted, threshold is DP (full)
            if (afull_threshold == 0) begin
                afull_threshold = DP;
            end
            $display("Determined afull threshold: %0d entries", afull_threshold);
            
            // Drain FIFO
            while (!empty) begin
                read_data();
                #1;
            end
            reset_dut();
        end
    endtask
    
    // Main test sequence
    initial begin
        // Determine afull threshold first
        determine_afull_threshold();
        
        // Check initial state after reset
        check_flags(0, 0, "after_reset");
        
        // Test 1: Fill to almost full (threshold-1 entries)
        $display("Test 1: Fill to almost full");
        for (int i = 0; i < afull_threshold-1; i++) begin
            write_data(i);
            #1;
            if (i < afull_threshold-2) begin
                check_flags(0, 0, $sformatf("after_write_%0d", i+1));
            end
        end
        // Check almost full condition
        check_flags(0, 1, "almost_full_condition");
        
        // Test 2: Write one more to make FIFO full
        $display("Test 2: Fill to full");
        write_data(DP-1);
        #1;
        check_flags(1, 1, "full_condition");
        
        // Test 3: Attempt write when full (should be ignored)
        $display("Test 3: Write when full");
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        #1;
        wr_en = 0;
        check_flags(1, 1, "write_when_full");
        
        // Test 4: Read one entry to deassert full
        $display("Test 4: Read to deassert full");
        read_data();
        #1;
        // After reading 1 from full, should not be full but still almost full
        check_flags(0, 1, "after_read_from_full");
        
        // Test 5: Read more to deassert almost full
        $display("Test 5: Read to deassert almost full");
        read_data();
        #1;
        // After reading 2 from full, should not be almost full
        check_flags(0, 0, "after_second_read");
        
        // Test 6: Fill back to almost full
        $display("Test 6: Refill to almost full");
        for (int i = 0; i < afull_threshold-2; i++) begin
            write_data(10+i);
            #1;
            check_flags(0, 0, $sformatf("after_write_%0d_of_%0d", i+1, afull_threshold-2));
        end
        write_data(10+afull_threshold-2);
        #1;
        check_flags(0, 1, "after_write_to_afull");
        
        // Test 7: Fill to full again
        $display("Test 7: Refill to full");
        write_data(12);
        #1;
        check_flags(1, 1, "refill_to_full");
        
        // Test 8: Read all entries to empty
        $display("Test 8: Drain FIFO");
        for (int i = 0; i < DP; i++) begin
            read_data();
            #1;
            if (i < DP-1) begin
                check_flags(0, 0, $sformatf("drain_read_%0d", i+1));
            end
        end
        check_flags(0, 0, "after_drain");
        
        // Test 9: Rapid write/read to test flag stability
        $display("Test 9: Rapid write/read");
        for (int i = 0; i < DP; i++) begin
            write_data(i+20);
            #1;
        end
        check_flags(1, 1, "rapid_fill");
        
        for (int i = 0; i < DP; i++) begin
            read_data();
            #1;
        end
        check_flags(0, 0, "rapid_drain");
        
        // Test 10: Write one, check not full/afull
        $display("Test 10: Single write");
        write_data(30);
        #1;
        check_flags(0, 0, "single_write");
        
        // Test 11: Write to almost full boundary
        $display("Test 11: Almost full boundary");
        for (int i = 0; i < afull_threshold-1; i++) begin
            write_data(31+i);
            #1;
        end
        check_flags(0, 1, "boundary_afull");
        
        // Test 12: Write to full boundary
        $display("Test 12: Full boundary");
        write_data(32);
        #1;
        check_flags(1, 1, "boundary_full");
        
        // Test 13: Read one, check full deasserted
        $display("Test 13: Full deassertion");
        read_data();
        #1;
        check_flags(0, 1, "full_deasserted");
        
        // Test 14: Read another, check afull deasserted
        $display("Test 14: Afull deassertion");
        read_data();
        #1;
        check_flags(0, 0, "afull_deasserted");
        
        // Test 15: Verify flags remain correct with no activity
        $display("Test 15: No activity");
        repeat(5) begin
            @(posedge wr_clk);
            #1;
            check_flags(0, 0, "no_activity");
        end
        
        // Test 16: Fill to full, then read all, checking flags at each step
        $display("Test 16: Full cycle with flag checks");
        for (int i = 0; i < DP; i++) begin
            write_data(i+40);
            #1;
        end
        check_flags(1, 1, "cycle_full");
        
        for (int i = 0; i < DP; i++) begin
            read_data();
            #1;
            if (i == 0) begin
                check_flags(0, 1, "cycle_after_first_read");
            end else if (i == 1) begin
                check_flags(0, 0, "cycle_after_second_read");
            end else begin
                check_flags(0, 0, $sformatf("cycle_after_read_%0d", i+1));
            end
        end
        
        // Test 17: Verify flags with simultaneous write and read
        $display("Test 17: Simultaneous write/read");
        // Fill to almost full
        for (int i = 0; i < afull_threshold-1; i++) begin
            write_data(i+50);
            #1;
        end
        check_flags(0, 1, "sim_afull");
        
        // Simultaneous write and read
        @(negedge wr_clk);
        @(negedge rd_clk);
        wr_en = 1;
        wr_data = 8'hAA;
        rd_en = 1;
        @(posedge wr_clk);
        @(posedge rd_clk);
        #1;
        wr_en = 0;
        rd_en = 0;
        // Should remain almost full (write and read cancel)
        check_flags(0, 1, "sim_write_read");
        
        // Test 18: Reset while full
        $display("Test 18: Reset while full");
        // Fill to full
        for (int i = 0; i < DP; i++) begin
            write_data(i+60);
            #1;
        end
        check_flags(1, 1, "pre_reset_full");
        
        reset_dut();
        check_flags(0, 0, "after_reset_full");
        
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

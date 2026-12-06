module tb_REQ_WRITE_STATUS;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer write_count;
    integer expected_level;
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk;
    end
    
    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );
    
    // Task to reset the FIFO
    task reset_fifo();
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            write_count = 0;
            expected_level = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            // Wait for CDC synchronization to settle
            repeat (10) @(posedge wclk);
            repeat (10) @(posedge rclk);
        end
    endtask
    
    // Task to perform a write operation
    task do_write();
        begin
            @(negedge wclk);
            wen = 1;
            // Wait for write to complete and CDC to settle
            repeat (4) @(posedge wclk);
            @(negedge wclk);
            #1;
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen not asserted during write");
            end
            write_count++;
            expected_level++;
            wen = 0;
            // Wait for CDC synchronization
            repeat (4) @(posedge wclk);
        end
    endtask
    
    // Task to check full status
    task check_full(input logic expected_full, input string scenario);
        begin
            @(negedge wclk);
            #1;
            if (wfull !== expected_full) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: wfull = %b, expected %b", scenario, wfull, expected_full);
            end
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full(input logic expected_almost_full, input string scenario);
        begin
            @(negedge wclk);
            #1;
            if (walmost_full !== expected_almost_full) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: walmost_full = %b, expected %b", scenario, walmost_full, expected_almost_full);
            end
        end
    endtask
    
    // Task to perform a read operation
    task do_read();
        begin
            @(negedge rclk);
            ren = 1;
            repeat (4) @(posedge rclk);
            @(negedge rclk);
            #1;
            ren = 0;
            // Wait for CDC synchronization
            repeat (6) @(posedge wclk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_not_full - FIFO should not be full after reset
        check_full(0, "fifo_not_full_after_reset");
        check_almost_full(0, "fifo_not_full_after_reset");
        
        // Test 2: below_almost_full - Fill to below almost full threshold
        // ALMOST_FULL_THRESH = 6, so almost full at level >= 2
        // Fill to level 1 (below almost full)
        do_write();
        check_full(0, "below_almost_full_level_1");
        check_almost_full(0, "below_almost_full_level_1");
        
        // Test 3: almost_full_boundary - Fill to exactly almost full threshold
        // Level 2 = RAM_DEPTH - ALMOST_FULL_THRESH = 8 - 6 = 2
        do_write(); // Level 2
        check_full(0, "almost_full_boundary_level_2");
        check_almost_full(1, "almost_full_boundary_level_2");
        
        // Continue filling to verify almost full remains asserted
        do_write(); // Level 3
        check_almost_full(1, "almost_full_level_3");
        
        do_write(); // Level 4
        check_almost_full(1, "almost_full_level_4");
        
        do_write(); // Level 5
        check_almost_full(1, "almost_full_level_5");
        
        do_write(); // Level 6
        check_almost_full(1, "almost_full_level_6");
        
        do_write(); // Level 7
        check_almost_full(1, "almost_full_level_7");
        
        // Test 4: fifo_full - Fill to exactly full
        do_write(); // Level 8 = RAM_DEPTH
        check_full(1, "fifo_full_level_8");
        check_almost_full(1, "fifo_full_level_8");
        
        // Verify no more writes accepted when full
        @(negedge wclk);
        wen = 1;
        repeat (4) @(posedge wclk);
        @(negedge wclk);
        #1;
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted when FIFO is full");
        end
        wen = 0;
        
        // Verify write pointer doesn't advance when full
        if (mem_waddr !== RAM_DEPTH) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] write address advanced when FIFO is full");
        end
        
        // Test 5: fifo_not_full - Read one item to make space
        do_read();
        
        // Check that full is deasserted after read
        check_full(0, "fifo_not_full_after_read");
        check_almost_full(1, "almost_full_after_read");
        
        // Test 6: Read more to go below almost full threshold
        do_read();
        
        // Level should be 6, still almost full
        check_almost_full(1, "almost_full_level_6_after_reads");
        
        // Read one more to go below almost full
        do_read();
        
        // Level should be 5, below almost full
        check_almost_full(0, "below_almost_full_after_reads");
        check_full(0, "fifo_not_full_after_reads");
        
        // Test 7: Fill back to full to verify full status again
        do_write(); // Level 6
        do_write(); // Level 7
        do_write(); // Level 8
        check_full(1, "fifo_full_again");
        check_almost_full(1, "almost_full_again");
        
        // Test 8: Verify almost full at boundary after reset
        reset_fifo();
        check_full(0, "fifo_not_full_after_second_reset");
        check_almost_full(0, "almost_full_not_after_second_reset");
        
        // Fill to exactly almost full threshold
        do_write(); // Level 1
        do_write(); // Level 2
        check_almost_full(1, "almost_full_boundary_after_second_reset");
        check_full(0, "fifo_not_full_at_almost_full_boundary");
        
        // Display success message
        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end
    
endmodule

module tb_REQ_WRITE_STATUS;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench control
    integer write_count;
    integer expected_level;
    
    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        forever #10 rclk = ~rclk;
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
    task reset_fifo;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(negedge wclk);
            @(negedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            write_count = 0;
            expected_level = 0;
            @(posedge wclk);
            @(posedge rclk);
        end
    endtask
    
    // Task to perform a write operation
    task write_operation;
        begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            if (mem_wen) begin
                write_count = write_count + 1;
                expected_level = expected_level + 1;
            end
            @(negedge wclk);
            wen = 0;
        end
    endtask
    
    // Task to check full status
    task check_full_status;
        input expected_full;
        begin
            #1;
            if (wfull !== expected_full) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull mismatch: expected %0d, got %0d at level %0d", 
                       expected_full, wfull, expected_level);
            end
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full_status;
        input expected_almost_full;
        begin
            #1;
            if (walmost_full !== expected_almost_full) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full mismatch: expected %0d, got %0d at level %0d", 
                       expected_almost_full, walmost_full, expected_level);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_not_full - FIFO should not be full when empty
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 2: below_almost_full - Fill up to below almost full threshold
        // ALMOST_FULL_THRESH = RAM_DEPTH - 2 = 6
        // Almost full when level >= 6
        // Fill to level 5 (below almost full)
        repeat (ALMOST_FULL_THRESH - 1) begin
            write_operation();
        end
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 3: almost_full_boundary - Fill to exactly almost full threshold
        // Level = 6 = ALMOST_FULL_THRESH
        write_operation();
        check_full_status(0);
        check_almost_full_status(1);
        
        // Test 4: Continue filling to just below full
        // Level = 7 (RAM_DEPTH - 1)
        write_operation();
        check_full_status(0);
        check_almost_full_status(1);
        
        // Test 5: fifo_full - Fill to full
        // Level = 8 = RAM_DEPTH
        write_operation();
        check_full_status(1);
        check_almost_full_status(1);
        
        // Test 6: Verify no more writes when full
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted when FIFO is full");
        end
        @(negedge wclk);
        wen = 0;
        
        // Test 7: Verify full deasserts after read
        // Perform a read to make space
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        if (mem_ren) begin
            expected_level = expected_level - 1;
        end
        @(negedge rclk);
        ren = 0;
        
        // Wait for CDC synchronization
        repeat (4) @(posedge wclk);
        #1;
        
        // Check full is deasserted
        if (wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull still asserted after read");
        end
        
        // Test 8: Verify almost full deasserts when level drops below threshold
        // After one read, level = 7, still >= 6, so almost full should still be asserted
        if (!walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full deasserted too early");
        end
        
        // Read more to drop below almost full threshold
        repeat (2) begin
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
            if (mem_ren) begin
                expected_level = expected_level - 1;
            end
            @(negedge rclk);
            ren = 0;
        end
        
        // Wait for CDC synchronization
        repeat (4) @(posedge wclk);
        #1;
        
        // Now level = 5, below almost full threshold
        if (walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full still asserted below threshold");
        end
        
        // Test 9: Verify can write again after reads
        write_operation();
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 10: Fill to full again to verify full re-asserts
        repeat (RAM_DEPTH - expected_level) begin
            write_operation();
        end
        check_full_status(1);
        check_almost_full_status(1);
        
        // Test 11: Verify write pointer doesn't wrap when full
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] Write occurred when FIFO full");
        end
        @(negedge wclk);
        wen = 0;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] Testbench timeout");
    end

endmodule

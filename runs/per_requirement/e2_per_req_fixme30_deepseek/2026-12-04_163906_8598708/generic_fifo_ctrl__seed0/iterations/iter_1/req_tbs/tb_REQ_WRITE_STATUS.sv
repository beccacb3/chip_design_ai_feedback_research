module tb_REQ_WRITE_STATUS;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // Derived threshold: almost full when level >= RAM_DEPTH - ALMOST_FULL_THRESH
    localparam ALMOST_FULL_LEVEL = RAM_DEPTH - ALMOST_FULL_THRESH; // = 2
    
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
    
    // Task to perform a read operation
    task read_operation;
        begin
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
    
    // Task to wait for CDC synchronization
    task wait_cdc;
        begin
            repeat (4) @(posedge wclk);
            #1;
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
        
        // Test 2: below_almost_full - Fill to level 1 (below almost full threshold of 2)
        write_operation();
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 3: almost_full_boundary - Fill to level 2 (exactly at almost full threshold)
        write_operation();
        check_full_status(0);
        check_almost_full_status(1);
        
        // Test 4: Continue filling to just below full (level 7)
        repeat (RAM_DEPTH - 2 - 1) begin
            write_operation();
        end
        check_full_status(0);
        check_almost_full_status(1);
        
        // Test 5: fifo_full - Fill to full (level 8)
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
        read_operation();
        wait_cdc();
        
        // Check full is deasserted
        if (wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull still asserted after read");
        end
        
        // Test 8: Verify almost full still asserted (level 7 >= 2)
        if (!walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full deasserted too early");
        end
        
        // Read more to drop below almost full threshold
        repeat (RAM_DEPTH - ALMOST_FULL_LEVEL) begin
            read_operation();
        end
        wait_cdc();
        
        // Now level = 1, below almost full threshold
        if (walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full still asserted below threshold");
        end
        
        // Test 9: Verify can write again after reads
        write_operation();
        check_full_status(0);
        check_almost_full_status(1); // level = 2, at threshold
        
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

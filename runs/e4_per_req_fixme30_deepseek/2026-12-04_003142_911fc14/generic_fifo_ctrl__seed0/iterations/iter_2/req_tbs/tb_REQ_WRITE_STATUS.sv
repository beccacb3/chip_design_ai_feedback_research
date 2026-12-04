module tb_REQ_WRITE_STATUS;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // Derived threshold for almost full (level >= depth - threshold)
    localparam ALMOST_FULL_LEVEL = RAM_DEPTH - ALMOST_FULL_THRESH;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench signals
    int write_count;
    int read_count;
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #5 rclk = ~rclk;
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
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        write_count = 0;
        read_count = 0;
        @(negedge wclk);
        @(negedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        @(negedge wclk);
        @(negedge rclk);
    endtask
    
    // Task to perform a write operation
    task write_operation();
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen !== 1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen not asserted during write");
        end
        write_count++;
        wen = 0;
        @(negedge wclk);
    endtask
    
    // Task to perform a read operation
    task read_operation();
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        if (mem_ren !== 1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_ren not asserted during read");
        end
        read_count++;
        ren = 0;
        @(negedge rclk);
    endtask
    
    // Task to check full status
    task check_full_status(input logic expected_full, input string scenario);
        @(negedge wclk);
        #1;
        if (wfull !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: wfull expected %0b, got %0b", 
                   scenario, expected_full, wfull);
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full_status(input logic expected_almost_full, input string scenario);
        @(negedge wclk);
        #1;
        if (walmost_full !== expected_almost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: walmost_full expected %0b, got %0b", 
                   scenario, expected_almost_full, walmost_full);
        end
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc_sync();
        repeat (4) @(negedge wclk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_not_full - FIFO should not be full when empty
        check_full_status(0, "fifo_not_full");
        check_almost_full_status(0, "fifo_not_full");
        
        // Test 2: below_almost_full - Fill to ALMOST_FULL_LEVEL-1
        // ALMOST_FULL_LEVEL = 2, so fill 1 item
        for (int i = 0; i < ALMOST_FULL_LEVEL - 1; i++) begin
            write_operation();
        end
        // Check status after 1 write (level = 1, below almost full threshold)
        check_full_status(0, "below_almost_full");
        check_almost_full_status(0, "below_almost_full");
        
        // Test 3: almost_full_boundary - Fill to ALMOST_FULL_LEVEL
        write_operation(); // Now level = 2 = ALMOST_FULL_LEVEL
        check_full_status(0, "almost_full_boundary");
        check_almost_full_status(1, "almost_full_boundary");
        
        // Test 4: fifo_full - Fill to RAM_DEPTH
        // Fill remaining items to reach full
        for (int i = 0; i < (RAM_DEPTH - ALMOST_FULL_LEVEL); i++) begin
            write_operation();
        end
        // Now level = 8 = RAM_DEPTH
        check_full_status(1, "fifo_full");
        check_almost_full_status(1, "fifo_full");
        
        // Verify no more writes allowed when full
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted when FIFO is full");
        end
        wen = 0;
        
        // Test 5: fifo_not_full after read - Read one item to make space
        read_operation();
        
        // Wait for CDC synchronization
        wait_cdc_sync();
        
        // Check that full is deasserted after read
        check_full_status(0, "fifo_not_full_after_read");
        
        // Test 6: below_almost_full after reads - Read more to go below almost full
        // Read 1 more item to go from level 7 to level 1
        read_operation();
        
        // Wait for CDC synchronization
        wait_cdc_sync();
        
        // Check status after reads
        check_full_status(0, "below_almost_full_after_reads");
        check_almost_full_status(0, "below_almost_full_after_reads");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] Testbench timeout");
    end
    
endmodule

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
    integer fifo_level;
    integer check_id;
    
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(negedge wclk);
            @(negedge wclk);
            wrst_n = 1;
            rrst_n = 1;
            @(negedge wclk);
            fifo_level = 0;
        end
    endtask
    
    // Task to write one word
    task write_word;
        begin
            @(negedge wclk);
            wen = 1;
            @(negedge wclk);
            wen = 0;
            if (!wfull) begin
                fifo_level = fifo_level + 1;
            end
        end
    endtask
    
    // Task to read one word
    task read_word;
        begin
            @(negedge rclk);
            ren = 1;
            @(negedge rclk);
            ren = 0;
            if (!rempty) begin
                fifo_level = fifo_level - 1;
            end
        end
    endtask
    
    // Task to check full status
    task check_full_status;
        input expected_full;
        begin
            @(negedge wclk);
            check_id = check_id + 1;
            if (wfull !== expected_full) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] Check %0d: wfull expected %0b, got %0b (fifo_level=%0d)", 
                       check_id, expected_full, wfull, fifo_level);
            end
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full_status;
        input expected_almost_full;
        begin
            @(negedge wclk);
            check_id = check_id + 1;
            if (walmost_full !== expected_almost_full) begin
                $fatal(1, "FAIL: [REQ_WRITE_STATUS] Check %0d: walmost_full expected %0b, got %0b (fifo_level=%0d)", 
                       check_id, expected_almost_full, walmost_full, fifo_level);
            end
        end
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc;
        begin
            repeat (4) @(negedge wclk);
        end
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        
        // Initialize
        fifo_level = 0;
        check_id = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: fifo_not_full - Initially empty, should not be full
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 2: Write until almost full boundary
        // ALMOST_FULL_THRESH = 6, so almost full at level >= 2
        // Write 1 word (level = 1, below almost full)
        write_word();
        check_full_status(0);
        check_almost_full_status(0); // Level 1 < 2, not almost full
        
        // Write 1 more word (level = 2, at almost full boundary)
        write_word();
        check_full_status(0);
        check_almost_full_status(1); // Level 2 >= 2, almost full
        
        // Test 3: below_almost_full - Write more but stay below full
        // Write until level = RAM_DEPTH - 1 (not full)
        for (i = 2; i < RAM_DEPTH - 1; i = i + 1) begin
            write_word();
            check_full_status(0);
            check_almost_full_status(1); // Still almost full
        end
        
        // Test 4: fifo_full - Write last word to fill FIFO
        write_word(); // Level = RAM_DEPTH
        check_full_status(1); // Should be full
        check_almost_full_status(1); // Still almost full
        
        // Test 5: Verify no more writes when full
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen should be 0 when full");
        end
        wen = 0;
        
        // Test 6: Read some data to leave full state
        // Read 1 word
        read_word();
        
        // Wait for CDC synchronization
        wait_cdc();
        
        // Should not be full anymore
        check_full_status(0);
        check_almost_full_status(1); // Still almost full (level = RAM_DEPTH-1)
        
        // Test 7: Read more to go below almost full
        // Need to read until level < 2 (below almost full threshold)
        // Current level = 7, need to read 6 more words to reach level 1
        for (i = 0; i < 6; i = i + 1) begin
            read_word();
        end
        
        // Wait for CDC synchronization
        wait_cdc();
        
        // Should not be almost full anymore (level = 1 < 2)
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 8: Fill again to verify full detection works after reads
        // Write until full again
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            write_word();
        end
        check_full_status(1);
        check_almost_full_status(1);
        
        // Test 9: Verify write enable is blocked when full
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen should be 0 when full (second check)");
        end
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

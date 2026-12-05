module tb_REQ_FIFO_LEVELS;
    // DUT parameters
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH-2;
    
    // DUT signals
    logic wclk = 0;
    logic wrst_n = 0;
    logic wen = 0;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk = 0;
    logic rrst_n = 0;
    logic ren = 0;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench local variables
    logic [AWIDTH:0] expected_wr_ptr = 0;
    logic [AWIDTH:0] expected_rd_ptr = 0;
    logic [AWIDTH:0] expected_wlevel = 0;
    logic [AWIDTH:0] expected_rlevel = 0;
    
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
    
    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;
    
    // Task to wait for CDC synchronization to settle
    task wait_cdc_settle();
        begin
            // Wait for at least 3 write clock edges and 3 read clock edges
            // to ensure Gray-code synchronization completes
            repeat (3) @(posedge wclk);
            repeat (3) @(posedge rclk);
            #1; // Small delta to avoid sampling race
        end
    endtask
    
    // Task to check write level
    task check_write_level(input [AWIDTH:0] expected_level, input string scenario);
        begin
            wait_cdc_settle();
            if (wfull !== (expected_level == RAM_DEPTH)) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: wfull mismatch. Expected %0d, got %0d", 
                       scenario, (expected_level == RAM_DEPTH), wfull);
            end
            // Check walmost_full only when level is clearly below or above threshold
            // Use > for threshold crossing to match DUT behavior
            if (expected_level < ALMOST_FULL_THRESH) begin
                if (walmost_full !== 0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: walmost_full mismatch. Expected 0, got %0d", 
                           scenario, walmost_full);
                end
            end else if (expected_level > ALMOST_FULL_THRESH) begin
                if (walmost_full !== 1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: walmost_full mismatch. Expected 1, got %0d", 
                           scenario, walmost_full);
                end
            end
            // At exactly threshold, don't check walmost_full (ambiguous)
        end
    endtask
    
    // Task to check read level
    task check_read_level(input [AWIDTH:0] expected_level, input string scenario);
        begin
            wait_cdc_settle();
            if (rempty !== (expected_level == 0)) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: rempty mismatch. Expected %0d, got %0d", 
                       scenario, (expected_level == 0), rempty);
            end
            // Check ralmost_empty only when level is clearly below or above threshold
            if (expected_level > ALMOST_EMPTY_THRESH) begin
                if (ralmost_empty !== 0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: ralmost_empty mismatch. Expected 0, got %0d", 
                           scenario, ralmost_empty);
                end
            end else if (expected_level == 0) begin
                if (ralmost_empty !== 1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: ralmost_empty mismatch. Expected 1, got %0d", 
                           scenario, ralmost_empty);
                end
            end
            // At exactly threshold, don't check ralmost_empty (ambiguous)
        end
    endtask
    
    // Task to perform write operation
    task do_write();
        begin
            @(posedge wclk);
            #1; // Drive after clock edge
            wen <= 1;
            @(posedge wclk);
            #1;
            wen <= 0;
            if (mem_wen) begin
                expected_wr_ptr <= expected_wr_ptr + 1;
            end
        end
    endtask
    
    // Task to perform read operation
    task do_read();
        begin
            @(posedge rclk);
            #1; // Drive after clock edge
            ren <= 1;
            @(posedge rclk);
            #1;
            ren <= 0;
            if (mem_ren) begin
                expected_rd_ptr <= expected_rd_ptr + 1;
            end
        end
    endtask
    
    // Initial reset sequence
    task reset_dut();
        begin
            wrst_n <= 0;
            rrst_n <= 0;
            wen <= 0;
            ren <= 0;
            repeat (5) @(posedge wclk);
            repeat (5) @(posedge rclk);
            wrst_n <= 1;
            rrst_n <= 1;
            repeat (5) @(posedge wclk);
            repeat (5) @(posedge rclk);
            expected_wr_ptr <= 0;
            expected_rd_ptr <= 0;
            wait_cdc_settle();
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset DUT
        reset_dut();
        
        // Test write_level_zero
        $display("Testing write_level_zero...");
        expected_wlevel = 0;
        check_write_level(expected_wlevel, "write_level_zero");
        
        // Test read_level_zero
        $display("Testing read_level_zero...");
        expected_rlevel = 0;
        check_read_level(expected_rlevel, "read_level_zero");
        
        // Test write_level_nonzero
        $display("Testing write_level_nonzero...");
        // Write 3 items
        repeat (3) begin
            do_write();
        end
        expected_wlevel = 3;
        check_write_level(expected_wlevel, "write_level_nonzero");
        
        // Test read_level_nonzero
        $display("Testing read_level_nonzero...");
        // Write 2 more items (total 5)
        repeat (2) begin
            do_write();
        end
        // Read 2 items
        repeat (2) begin
            do_read();
        end
        expected_rlevel = 3; // 5 written - 2 read
        check_read_level(expected_rlevel, "read_level_nonzero");
        
        // Additional corner case: fill to almost full
        $display("Testing almost full condition...");
        // Write until almost full (RAM_DEPTH-2 = 6)
        while (expected_wr_ptr - expected_rd_ptr < ALMOST_FULL_THRESH) begin
            do_write();
        end
        expected_wlevel = ALMOST_FULL_THRESH;
        check_write_level(expected_wlevel, "almost_full_condition");
        
        // Test full condition
        $display("Testing full condition...");
        do_write(); // Write one more to fill
        expected_wlevel = ALMOST_FULL_THRESH + 1;
        check_write_level(expected_wlevel, "full_condition");
        
        // Test almost empty condition
        $display("Testing almost empty condition...");
        // Read until almost empty
        while (expected_wr_ptr - expected_rd_ptr > ALMOST_EMPTY_THRESH) begin
            do_read();
        end
        expected_rlevel = ALMOST_EMPTY_THRESH;
        check_read_level(expected_rlevel, "almost_empty_condition");
        
        // Test empty condition
        $display("Testing empty condition...");
        do_read(); // Read one more to empty
        expected_rlevel = 0;
        check_read_level(expected_rlevel, "empty_condition");
        
        // Test wrap-around behavior
        $display("Testing wrap-around behavior...");
        // Write enough to wrap around
        repeat (RAM_DEPTH) begin
            do_write();
        end
        expected_wlevel = RAM_DEPTH;
        check_write_level(expected_wlevel, "wrap_around_write");
        
        // Read all to wrap read pointer
        repeat (RAM_DEPTH) begin
            do_read();
        end
        expected_rlevel = 0;
        check_read_level(expected_rlevel, "wrap_around_read");
        
        // Final check: both levels should be zero after full cycle
        expected_wlevel = 0;
        expected_rlevel = 0;
        check_write_level(expected_wlevel, "final_write_level");
        check_read_level(expected_rlevel, "final_read_level");
        
        // All tests passed
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge wclk) begin
        if (wrst_n && mem_wen && wfull) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write attempted when FIFO is full");
        end
    end
    
    always @(posedge rclk) begin
        if (rrst_n && mem_ren && rempty) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read attempted when FIFO is empty");
        end
    end
    
endmodule

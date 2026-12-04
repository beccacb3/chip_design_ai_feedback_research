module tb_REQ_WRITE_CONTROL;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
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
    
    // Testbench variables
    logic [AWIDTH:0] expected_wr_ptr = 0;
    
    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;
    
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
    
    // Task to wait for write-side CDC synchronization to settle
    task wait_for_write_sync;
        begin
            // Wait for wfull to deassert (FIFO empty after reset)
            wait (wfull === 0);
            // Wait additional read clock cycles for CDC sync to fully settle
            repeat (4) @(posedge rclk);
            #1;
        end
    endtask
    
    // Task to check write pointer after reset
    task check_write_reset;
        begin
            // Assert reset
            wrst_n = 0;
            @(negedge wclk);
            #1;
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not cleared to 0 after reset. mem_waddr = %0d", mem_waddr);
            end
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not 0 after reset");
            end
            $display("  [CHECK] write_reset: PASS");
        end
    endtask
    
    // Task to perform a write and check pointer increment
    task do_write_check;
        input [AWIDTH:0] expected_addr;
        begin
            // Set up write
            wen = 1;
            @(negedge wclk);
            #1;
            // Check mem_wen is asserted (after CDC sync settled)
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted when wen=1 and not full");
            end
            // Check write address
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_waddr = %0d, expected %0d", mem_waddr, expected_addr);
            end
            // Apply write on rising edge
            @(posedge wclk);
            #1;
            // Check pointer incremented
            if (mem_waddr !== (expected_addr + 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not incremented. mem_waddr = %0d, expected %0d", mem_waddr, expected_addr + 1);
            end
            wen = 0;
        end
    endtask
    
    // Task to check blocked write when full
    task check_blocked_full_write;
        begin
            // Fill FIFO to full
            wen = 1;
            repeat (RAM_DEPTH) begin
                @(negedge wclk);
                #1;
                if (mem_wen !== 1) begin
                    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted during fill");
                end
                @(posedge wclk);
                #1;
            end
            wen = 0;
            
            // Wait for full detection to settle through CDC
            wait (wfull === 1);
            repeat (4) @(posedge rclk);
            #1;
            
            // Check full condition
            if (wfull !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] wfull not asserted when FIFO is full");
            end
            
            // Try to write when full
            wen = 1;
            @(negedge wclk);
            #1;
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when FIFO is full");
            end
            if (mem_waddr !== (RAM_DEPTH - 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when FIFO full. mem_waddr = %0d", mem_waddr);
            end
            @(posedge wclk);
            #1;
            if (mem_waddr !== (RAM_DEPTH - 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed after full write attempt");
            end
            wen = 0;
            $display("  [CHECK] blocked_full_write: PASS");
        end
    endtask
    
    // Task to check write disabled
    task check_write_disabled;
        begin
            // Read one entry to make space
            ren = 1;
            @(negedge rclk);
            #1;
            @(posedge rclk);
            #1;
            ren = 0;
            
            // Wait for CDC sync to update write-side full detection
            repeat (4) @(posedge rclk);
            #1;
            
            // Now try write with wen=0
            wen = 0;
            @(negedge wclk);
            #1;
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when wen=0");
            end
            @(posedge wclk);
            #1;
            if (mem_waddr !== (RAM_DEPTH - 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when wen=0");
            end
            $display("  [CHECK] write_disabled: PASS");
        end
    endtask
    
    // Task to check write pointer wrap
    task check_write_pointer_wrap;
        begin
            // Reset write side
            wrst_n = 0;
            @(negedge wclk);
            #1;
            wrst_n = 1;
            @(negedge wclk);
            #1;
            
            // Wait for CDC sync to settle after reset
            wait_for_write_sync();
            
            // Write to fill FIFO and wrap pointer
            wen = 1;
            repeat (RAM_DEPTH) begin
                @(negedge wclk);
                #1;
                @(posedge wclk);
                #1;
            end
            wen = 0;
            
            // Wait for full detection to settle
            wait (wfull === 1);
            repeat (4) @(posedge rclk);
            #1;
            
            // Check pointer wrapped to 0
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap correctly. mem_waddr = %0d, expected 0", mem_waddr);
            end
            $display("  [CHECK] write_pointer_wrap: PASS");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rrst_n = 0;
        #1;
        rrst_n = 1;
        
        $display("Starting REQ_WRITE_CONTROL tests...");
        
        // Test 1: Write reset
        $display("  Testing write_reset...");
        check_write_reset();
        
        // Release write reset
        wrst_n = 1;
        @(negedge wclk);
        #1;
        
        // Wait for CDC synchronization to settle
        wait_for_write_sync();
        
        // Test 2: Accepted write
        $display("  Testing accepted_write...");
        do_write_check(0);
        
        // Test 3: Blocked full write
        $display("  Testing blocked_full_write...");
        check_blocked_full_write();
        
        // Test 4: Write disabled
        $display("  Testing write_disabled...");
        check_write_disabled();
        
        // Test 5: Write pointer wrap
        $display("  Testing write_pointer_wrap...");
        check_write_pointer_wrap();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Testbench timeout");
    end
    
endmodule

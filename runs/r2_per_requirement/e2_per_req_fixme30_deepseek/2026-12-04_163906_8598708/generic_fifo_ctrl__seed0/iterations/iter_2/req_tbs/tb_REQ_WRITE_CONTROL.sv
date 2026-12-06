module tb_REQ_WRITE_CONTROL;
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
    reg [AWIDTH:0] expected_waddr;
    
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
    
    // Task to check write pointer after reset
    task check_write_reset;
        begin
            // Apply reset
            wrst_n = 0;
            wen = 0;
            ren = 0;
            rrst_n = 0;
            @(posedge wclk);
            #1;
            // Check write pointer is zero
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not cleared to zero after reset. Expected 0, got %0d", mem_waddr);
            end
            // Check mem_wen is deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen should be 0 after reset");
            end
            // Release reset
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            #1;
        end
    endtask
    
    // Task to check accepted write
    task check_accepted_write;
        input [AWIDTH:0] current_addr;
        input [AWIDTH:0] next_addr;
        begin
            // Setup write
            wen = 1;
            ren = 0;
            @(posedge wclk);
            #1;
            // Check mem_wen is asserted
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen should be 1 for accepted write");
            end
            // Check write address is the next address (pointer incremented)
            if (mem_waddr !== next_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address mismatch. Expected %0d, got %0d", next_addr, mem_waddr);
            end
            // Update expected address for next write
            expected_waddr = next_addr;
        end
    endtask
    
    // Task to check blocked write when full
    task check_blocked_full_write;
        input [AWIDTH:0] expected_addr;
        begin
            // Try to write when full
            wen = 1;
            @(posedge wclk);
            #1;
            // Check mem_wen is deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen should be 0 when FIFO is full");
            end
            // Check write address unchanged
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address should not change when FIFO is full. Expected %0d, got %0d", expected_addr, mem_waddr);
            end
        end
    endtask
    
    // Task to check write disabled
    task check_write_disabled;
        input [AWIDTH:0] expected_addr;
        begin
            // Disable write
            wen = 0;
            @(posedge wclk);
            #1;
            // Check mem_wen is deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen should be 0 when write is disabled");
            end
            // Check write address unchanged
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address should not change when write is disabled. Expected %0d, got %0d", expected_addr, mem_waddr);
            end
        end
    endtask
    
    // Task to check write pointer wrap
    task check_write_pointer_wrap;
        begin
            // Reset FIFO
            wrst_n = 0;
            @(posedge wclk);
            #1;
            wrst_n = 1;
            @(posedge wclk);
            #1;
            
            // Write to fill FIFO completely
            wen = 1;
            ren = 0;
            expected_waddr = 0;
            repeat (RAM_DEPTH) begin
                @(posedge wclk);
                #1;
                // Check write was accepted
                if (mem_wen !== 1) begin
                    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write should be accepted when filling FIFO");
                end
                // Check address matches expected
                if (mem_waddr !== expected_waddr) begin
                    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address mismatch during fill. Expected %0d, got %0d", expected_waddr, mem_waddr);
                end
                expected_waddr = expected_waddr + 1;
            end
            
            // Read one to make space
            ren = 1;
            @(posedge wclk);
            #1;
            ren = 0;
            
            // Write one more - this should wrap around
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            
            // Check write address wrapped to 1 (since we read one, write pointer should be 1)
            if (mem_waddr !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer should wrap to 1, got %0d", mem_waddr);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Wait for initial reset
        #20;
        
        // Test 1: Write reset
        $display("Testing write reset...");
        check_write_reset;
        
        // Test 2: Accepted write
        $display("Testing accepted write...");
        expected_waddr = 0;
        check_accepted_write(0, 1);
        check_accepted_write(1, 2);
        check_accepted_write(2, 3);
        
        // Test 3: Blocked write when full
        $display("Testing blocked write when full...");
        // Fill FIFO to full (3 writes already done, need 5 more)
        wen = 1;
        ren = 0;
        repeat (RAM_DEPTH - 3) begin
            @(posedge wclk);
            #1;
            // Check write was accepted
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write should be accepted when filling FIFO");
            end
            // Check address matches expected
            if (mem_waddr !== expected_waddr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address mismatch during fill. Expected %0d, got %0d", expected_waddr, mem_waddr);
            end
            expected_waddr = expected_waddr + 1;
        end
        // Now FIFO should be full
        if (!wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO should be full after filling");
        end
        // Expected address should be 8 (RAM_DEPTH) after 8 writes
        check_blocked_full_write(RAM_DEPTH);
        
        // Test 4: Write disabled
        $display("Testing write disabled...");
        // Read one to make space
        ren = 1;
        @(posedge wclk);
        #1;
        ren = 0;
        check_write_disabled(RAM_DEPTH);
        
        // Test 5: Write pointer wrap
        $display("Testing write pointer wrap...");
        check_write_pointer_wrap;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Testbench timeout");
    end
    
endmodule

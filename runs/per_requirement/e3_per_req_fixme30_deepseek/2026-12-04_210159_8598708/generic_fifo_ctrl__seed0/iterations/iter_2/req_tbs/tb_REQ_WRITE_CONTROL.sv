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
    
    // Task to apply reset
    task apply_reset;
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
        end
    endtask
    
    // Task to check write reset
    task check_write_reset;
        begin
            apply_reset();
            // Check write pointer reset to zero
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not reset to zero, got %0d", mem_waddr);
            end
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not deasserted during reset");
            end
        end
    endtask
    
    // Task to check accepted write
    task check_accepted_write;
        input [AWIDTH:0] expected_addr;
        begin
            // Setup write before clock edge
            wen = 1;
            ren = 0;
            @(negedge wclk);
            // Check mem_wen asserted
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted for accepted write");
            end
            // Check write address before edge (pre-increment value)
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address mismatch, expected %0d got %0d", 
                       expected_addr, mem_waddr);
            end
            // Wait for clock edge to increment
            @(posedge wclk);
            @(negedge wclk);
            // Check pointer incremented
            if (mem_waddr !== (expected_addr + 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not incremented, expected %0d got %0d",
                       expected_addr + 1, mem_waddr);
            end
            wen = 0;
        end
    endtask
    
    // Task to check blocked write when full
    task check_blocked_full_write;
        input [AWIDTH:0] expected_addr;
        begin
            // Fill FIFO to full
            wen = 1;
            ren = 0;
            repeat (RAM_DEPTH) begin
                @(negedge wclk);
                @(posedge wclk);
            end
            @(negedge wclk);
            // Check FIFO is full
            if (wfull !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO not full after filling");
            end
            // Try to write when full
            wen = 1;
            @(negedge wclk);
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when FIFO full");
            end
            // Check write pointer not incremented (pre-edge value)
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when FIFO full");
            end
            // Wait for edge and verify no change
            @(posedge wclk);
            @(negedge wclk);
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed after full write attempt");
            end
            wen = 0;
        end
    endtask
    
    // Task to check write disabled
    task check_write_disabled;
        input [AWIDTH:0] expected_addr;
        begin
            // Disable write
            wen = 0;
            @(negedge wclk);
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when write disabled");
            end
            // Check write pointer unchanged (pre-edge value)
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when write disabled");
            end
            // Wait for edge and verify no change
            @(posedge wclk);
            @(negedge wclk);
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed after disabled write");
            end
        end
    endtask
    
    // Task to check write pointer wrap
    task check_write_pointer_wrap;
        begin
            // Fill FIFO to full
            wen = 1;
            ren = 0;
            repeat (RAM_DEPTH) begin
                @(negedge wclk);
                @(posedge wclk);
            end
            @(negedge wclk);
            // Read one item to make space
            ren = 1;
            @(negedge wclk);
            @(posedge wclk);
            @(negedge wclk);
            ren = 0;
            // Write one item - should wrap to 0
            wen = 1;
            @(negedge wclk);
            // Check write pointer wrapped to 0 (pre-edge value)
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap to 0, got %0d", mem_waddr);
            end
            // Check mem_wen asserted
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted for wrap write");
            end
            // Wait for edge and verify wrap occurred
            @(posedge wclk);
            @(negedge wclk);
            if (mem_waddr !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not increment after wrap, got %0d", mem_waddr);
            end
            wen = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Test 1: Write reset
        check_write_reset();
        $display("PASS: [REQ_WRITE_CONTROL] Write reset test");
        
        // Test 2: Accepted write
        check_accepted_write(0);
        $display("PASS: [REQ_WRITE_CONTROL] Accepted write test");
        
        // Test 3: Write disabled
        check_write_disabled(1);
        $display("PASS: [REQ_WRITE_CONTROL] Write disabled test");
        
        // Test 4: Blocked full write
        apply_reset();
        check_blocked_full_write(0);
        $display("PASS: [REQ_WRITE_CONTROL] Blocked full write test");
        
        // Test 5: Write pointer wrap
        apply_reset();
        check_write_pointer_wrap();
        $display("PASS: [REQ_WRITE_CONTROL] Write pointer wrap test");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Test timeout");
    end
    
endmodule

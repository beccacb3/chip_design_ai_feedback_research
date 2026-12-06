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
    integer errors = 0;
    reg [AWIDTH:0] expected_waddr;
    reg expected_mem_wen;
    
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
    
    // Task to check write reset
    task check_write_reset;
        begin
            // Assert reset
            wrst_n = 0;
            wen = 0;
            ren = 0;
            rrst_n = 0;
            #10;
            
            // Check write pointer reset to zero
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not reset to zero, got %0d", mem_waddr);
            end
            
            // Check mem_wen is deasserted during reset
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not deasserted during reset");
            end
            
            // Deassert reset
            wrst_n = 1;
            rrst_n = 1;
            #10;
        end
    endtask
    
    // Task to check accepted write
    task check_accepted_write;
        input [AWIDTH:0] expected_addr;
        begin
            // Setup write
            wen = 1;
            ren = 0;
            #10;
            
            // Check mem_wen asserted
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted for accepted write");
            end
            
            // Check write address
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address mismatch, expected %0d got %0d", 
                       expected_addr, mem_waddr);
            end
            
            // Check pointer increment on clock edge
            #10; // Wait for clock edge
            if (mem_waddr !== (expected_addr + 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not incremented, expected %0d got %0d",
                       expected_addr + 1, mem_waddr);
            end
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
                #10;
            end
            
            // Check FIFO is full
            if (wfull !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO not full after filling");
            end
            
            // Try to write when full
            wen = 1;
            #10;
            
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when FIFO full");
            end
            
            // Check write pointer not incremented
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when FIFO full");
            end
        end
    endtask
    
    // Task to check write disabled
    task check_write_disabled;
        input [AWIDTH:0] expected_addr;
        begin
            // Disable write
            wen = 0;
            #10;
            
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when write disabled");
            end
            
            // Check write pointer unchanged
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when write disabled");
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
                #10;
            end
            
            // Read one item to make space
            ren = 1;
            #10;
            ren = 0;
            #10;
            
            // Write one item - should wrap to 0
            wen = 1;
            #10;
            
            // Check write pointer wrapped to 0
            if (mem_waddr !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap to 0, got %0d", mem_waddr);
            end
            
            // Check mem_wen asserted
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted for wrap write");
            end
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
        // Reset first
        wrst_n = 0;
        #10;
        wrst_n = 1;
        #10;
        
        // Fill FIFO and test blocked write
        check_blocked_full_write(0);
        $display("PASS: [REQ_WRITE_CONTROL] Blocked full write test");
        
        // Test 5: Write pointer wrap
        // Reset first
        wrst_n = 0;
        #10;
        wrst_n = 1;
        #10;
        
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

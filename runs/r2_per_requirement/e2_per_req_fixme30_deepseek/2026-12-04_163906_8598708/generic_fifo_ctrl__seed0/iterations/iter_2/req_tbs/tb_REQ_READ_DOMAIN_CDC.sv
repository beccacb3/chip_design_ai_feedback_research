module tb_REQ_READ_DOMAIN_CDC;
    // Parameters matching DUT defaults
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH-2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Internal signals for checking (hierarchical references)
    logic [AWIDTH:0] wr_ptr, rd_ptr;
    logic [AWIDTH:0] wr_gray, rd_gray;
    logic [AWIDTH:0] wr_gray_reg, rd_gray_reg;
    logic [AWIDTH:0] wr_gray_meta, rd_gray_meta;
    logic [AWIDTH:0] wr_gray_sync, rd_gray_sync;
    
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
    
    // Hierarchical references to internal signals
    assign wr_ptr = dut.wr_ptr;
    assign rd_ptr = dut.rd_ptr;
    assign wr_gray = dut.wr_gray;
    assign rd_gray = dut.rd_gray;
    assign wr_gray_reg = dut.wr_gray_reg;
    assign rd_gray_reg = dut.rd_gray_reg;
    assign wr_gray_meta = dut.wr_gray_meta;
    assign rd_gray_meta = dut.rd_gray_meta;
    assign wr_gray_sync = dut.wr_gray_sync;
    assign rd_gray_sync = dut.rd_gray_sync;
    
    // Testbench control
    initial begin
        // Initialize inputs
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Release resets
        @(posedge wclk);
        #1 wrst_n = 1;
        @(posedge rclk);
        #1 rrst_n = 1;
        
        // Test 1: read_domain_reset - Check sync registers cleared on read reset
        test_read_domain_reset();
        
        // Test 2: write_pointer_crossing - Check write pointer propagates through sync
        test_write_pointer_crossing();
        
        // Test 3: write_pointer_settled - Check sync registers settle after writes
        test_write_pointer_settled();
        
        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end
    
    // Task: Test read domain reset clears sync registers
    task test_read_domain_reset();
        logic [AWIDTH:0] expected_zero;
        expected_zero = '0;
        
        // Assert read reset
        @(negedge rclk);
        rrst_n = 0;
        
        // Wait for reset to propagate
        repeat (3) @(posedge rclk);
        #1;
        
        // Check all read domain sync registers are zero
        if (rd_gray_reg !== expected_zero)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset");
        if (wr_gray_meta !== expected_zero)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset");
        if (wr_gray_sync !== expected_zero)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset");
        
        // Release read reset
        @(negedge rclk);
        rrst_n = 1;
        #1;
        
        $display("  read_domain_reset: PASS");
    endtask
    
    // Task: Test write pointer crossing through synchronizer
    task test_write_pointer_crossing();
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_wr_gray_sync;
        
        // Perform some writes to advance write pointer
        @(negedge wclk);
        wen = 1;
        repeat (3) @(posedge wclk);
        #1;
        wen = 0;
        
        // Capture expected write gray code
        expected_wr_gray = wr_gray;
        
        // Wait for synchronization to complete (2 read clock cycles)
        repeat (4) @(posedge rclk);
        #1;
        
        // Check rd_gray_reg captures current read gray code
        if (rd_gray_reg !== rd_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not capturing read gray code");
        
        // Check write gray code passed through synchronizer
        if (wr_gray_meta !== expected_wr_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not capturing write gray code");
        
        // Check final synchronized value (may need more cycles for full propagation)
        repeat (2) @(posedge rclk);
        #1;
        
        if (wr_gray_sync !== expected_wr_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled to expected value");
        
        $display("  write_pointer_crossing: PASS");
    endtask
    
    // Task: Test write pointer settled state
    task test_write_pointer_settled();
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_rd_gray;
        
        // Perform more writes to create a known state
        @(negedge wclk);
        wen = 1;
        repeat (2) @(posedge wclk);
        #1;
        wen = 0;
        
        // Capture expected values
        expected_wr_gray = wr_gray;
        expected_rd_gray = rd_gray;
        
        // Wait for synchronization to complete
        repeat (6) @(posedge rclk);
        #1;
        
        // Check all sync registers have settled
        if (rd_gray_reg !== expected_rd_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not settled");
        if (wr_gray_meta !== expected_wr_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not settled");
        if (wr_gray_sync !== expected_wr_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled");
        
        // Verify no further changes after settling
        repeat (2) @(posedge rclk);
        #1;
        
        if (wr_gray_sync !== expected_wr_gray)
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync changed after settling");
        
        $display("  write_pointer_settled: PASS");
    endtask
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Testbench timeout");
    end
    
endmodule

module tb_REQ_WRITE_DOMAIN_CDC;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_waddr, mem_raddr;

    // Testbench signals
    logic [AWIDTH:0] expected_wr_ptr, expected_rd_ptr;
    logic [AWIDTH:0] expected_wr_gray, expected_rd_gray;
    logic [AWIDTH:0] expected_wr_gray_reg, expected_rd_gray_meta, expected_rd_gray_sync;
    int test_count;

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
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end

    initial begin
        forever #7 rclk = ~rclk;
    end

    // Gray code conversion function
    function automatic logic [AWIDTH:0] to_gray(input logic [AWIDTH:0] binary);
        to_gray = (binary >> 1) ^ binary;
    endfunction

    // Task: Apply reset
    task automatic apply_reset();
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        @(posedge wclk);
        #1;
        wrst_n = 1;
        rrst_n = 1;
        #1;
    endtask

    // Task: Check write domain reset
    task automatic check_write_domain_reset();
        // After reset, all write domain sync registers should be zero
        #1;
        if (dut.wr_gray_reg !== 0)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared after reset");
        if (dut.rd_gray_meta !== 0)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared after reset");
        if (dut.rd_gray_sync !== 0)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared after reset");
        $display("  [CHECK] Write domain reset: PASS");
    endtask

    // Task: Perform write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        wen = 0;
        #1;
    endtask

    // Task: Perform read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        #1;
    endtask

    // Task: Check read pointer crossing
    task automatic check_read_pointer_crossing();
        logic [AWIDTH:0] expected_rd_gray_val;
        logic [AWIDTH:0] expected_rd_gray_meta_val;
        
        // Initialize pointers
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        
        // Perform some writes to create non-zero pointers
        repeat (3) do_write();
        expected_wr_ptr = 3;
        
        // Perform reads to advance read pointer
        repeat (2) do_read();
        expected_rd_ptr = 2;
        
        // Wait for write clock edge to allow synchronizer to update
        // Need to wait for the write clock to sample the new read pointer
        @(posedge wclk);
        #1;
        
        // Check that wr_gray_reg captures current write gray code
        expected_wr_gray = to_gray(expected_wr_ptr);
        if (dut.wr_gray_reg !== expected_wr_gray)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch after writes");
        
        // Check that rd_gray_meta captures read gray code (first stage)
        // Wait for another write clock edge to ensure rd_gray_meta has updated
        @(posedge wclk);
        #1;
        
        expected_rd_gray = to_gray(expected_rd_ptr);
        expected_rd_gray_meta_val = expected_rd_gray;
        if (dut.rd_gray_meta !== expected_rd_gray_meta_val)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta mismatch after reads");
        
        $display("  [CHECK] Read pointer crossing: PASS");
    endtask

    // Task: Check read pointer settled
    task automatic check_read_pointer_settled();
        logic [AWIDTH:0] expected_rd_gray_sync_val;
        
        // After multiple write clock cycles, rd_gray_sync should match rd_gray_meta
        repeat (3) @(posedge wclk);
        #1;
        
        expected_rd_gray_sync_val = dut.rd_gray_meta;
        if (dut.rd_gray_sync !== expected_rd_gray_sync_val)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled to rd_gray_meta");
        
        // Verify rd_gray_sync matches the actual read pointer gray code
        expected_rd_gray = to_gray(expected_rd_ptr);
        if (dut.rd_gray_sync !== expected_rd_gray)
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync mismatch with expected read gray code");
        
        $display("  [CHECK] Read pointer settled: PASS");
    endtask

    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Wait for initial clock
        @(posedge wclk);
        #1;
        
        // Test 1: Write domain reset
        $display("Running write domain reset test...");
        apply_reset();
        check_write_domain_reset();
        test_count++;
        
        // Test 2: Read pointer crossing
        $display("Running read pointer crossing test...");
        check_read_pointer_crossing();
        test_count++;
        
        // Test 3: Read pointer settled
        $display("Running read pointer settled test...");
        check_read_pointer_settled();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Testbench timeout");
    end

endmodule

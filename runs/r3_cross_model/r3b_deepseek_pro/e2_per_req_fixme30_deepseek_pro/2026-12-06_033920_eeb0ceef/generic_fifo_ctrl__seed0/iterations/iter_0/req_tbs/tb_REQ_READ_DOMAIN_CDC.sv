module tb_REQ_READ_DOMAIN_CDC;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // Testbench signals
    logic wclk;
    logic wrst_n;
    logic wen;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk;
    logic rrst_n;
    logic ren;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;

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
    always #5 wclk = ~wclk;  // 100 MHz write clock
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock (asynchronous)

    // Task to wait for a number of write clock cycles
    task automatic wait_wclk(int n);
        repeat (n) @(posedge wclk);
    endtask

    // Task to wait for a number of read clock cycles
    task automatic wait_rclk(int n);
        repeat (n) @(posedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(posedge wclk);
        wen <= 1'b1;
        @(posedge wclk);
        wen <= 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren <= 1'b1;
        @(posedge rclk);
        ren <= 1'b0;
    endtask

    // Task to assert write reset
    task automatic assert_wrst();
        @(posedge wclk);
        wrst_n <= 1'b0;
        @(posedge wclk);
        wrst_n <= 1'b1;
    endtask

    // Task to assert read reset
    task automatic assert_rrst();
        @(posedge rclk);
        rrst_n <= 1'b0;
        @(posedge rclk);
        rrst_n <= 1'b1;
    endtask

    // Task to check read domain synchronization registers after reset
    task automatic check_read_domain_reset();
        // After read reset, rd_gray_reg, wr_gray_meta, wr_gray_sync should be zero
        // We need to wait for the reset to propagate and synchronize
        wait_rclk(3);
        // Check internal signals via hierarchical paths
        if (dut.rd_gray_reg !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not zero after read reset. Got %0d", dut.rd_gray_reg);
        end
        if (dut.wr_gray_meta !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not zero after read reset. Got %0d", dut.wr_gray_meta);
        end
        if (dut.wr_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not zero after read reset. Got %0d", dut.wr_gray_sync);
        end
        $display("PASS: Read domain reset check - all synchronization registers cleared");
    endtask

    // Task to check write pointer crossing to read domain
    task automatic check_write_pointer_crossing();
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] captured_wr_gray_meta;
        logic [AWIDTH:0] captured_wr_gray_sync;
        integer i;

        // Write some data to advance write pointer
        for (i = 0; i < 3; i++) begin
            do_write();
        end

        // Wait for synchronization to complete (2 rclk cycles for double-flop + 1 for gray_reg)
        wait_rclk(5);

        // Calculate expected write gray code
        expected_wr_gray = dut.wr_ptr ^ (dut.wr_ptr >> 1);

        // Check that wr_gray_sync eventually matches the expected write gray code
        // The synchronization takes 2 rclk cycles after wr_gray_reg captures
        captured_wr_gray_sync = dut.wr_gray_sync;
        if (captured_wr_gray_sync !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync mismatch. Expected %0d, Got %0d",
                   expected_wr_gray, captured_wr_gray_sync);
        end
        $display("PASS: Write pointer crossing check - wr_gray_sync matches expected value");
    endtask

    // Task to check write pointer settled in read domain
    task automatic check_write_pointer_settled();
        logic [AWIDTH:0] prev_wr_gray_sync;
        logic [AWIDTH:0] current_wr_gray_sync;
        integer i;

        // Write more data to advance write pointer further
        for (i = 0; i < 2; i++) begin
            do_write();
        end

        // Wait for synchronization
        wait_rclk(5);

        // Capture current synchronized value
        current_wr_gray_sync = dut.wr_gray_sync;

        // Wait several read cycles without any write activity
        wait_rclk(10);

        // Check that wr_gray_sync remains stable (settled)
        if (dut.wr_gray_sync !== current_wr_gray_sync) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled. Changed from %0d to %0d",
                   current_wr_gray_sync, dut.wr_gray_sync);
        end
        $display("PASS: Write pointer settled check - wr_gray_sync remains stable without write activity");
    endtask

    // Task to check rd_gray_reg updates on read clock
    task automatic check_rd_gray_reg_update();
        logic [AWIDTH:0] expected_rd_gray;
        logic [AWIDTH:0] captured_rd_gray_reg;

        // Perform a read operation to advance read pointer
        do_read();

        // Wait for read clock cycle to capture
        wait_rclk(2);

        // Calculate expected read gray code
        expected_rd_gray = dut.rd_ptr ^ (dut.rd_ptr >> 1);
        captured_rd_gray_reg = dut.rd_gray_reg;

        if (captured_rd_gray_reg !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg mismatch. Expected %0d, Got %0d",
                   expected_rd_gray, captured_rd_gray_reg);
        end
        $display("PASS: rd_gray_reg update check - matches expected read gray code");
    endtask

    // Task to check two-stage synchronizer operation
    task automatic check_two_stage_synchronizer();
        logic [AWIDTH:0] wr_gray_value;
        logic [AWIDTH:0] meta_stage;
        logic [AWIDTH:0] sync_stage;
        integer i;

        // Write more data to create a new write pointer value
        for (i = 0; i < 2; i++) begin
            do_write();
        end

        // Wait for write gray to be registered
        wait_wclk(2);
        wr_gray_value = dut.wr_gray;

        // Wait for first synchronization stage (meta)
        wait_rclk(2);
        meta_stage = dut.wr_gray_meta;

        // Check that meta stage captured the write gray value
        if (meta_stage !== wr_gray_value) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] First sync stage (wr_gray_meta) mismatch. Expected %0d, Got %0d",
                   wr_gray_value, meta_stage);
        end

        // Wait for second synchronization stage (sync)
        wait_rclk(2);
        sync_stage = dut.wr_gray_sync;

        // Check that sync stage matches meta stage (after propagation)
        if (sync_stage !== meta_stage) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Second sync stage (wr_gray_sync) mismatch. Expected %0d, Got %0d",
                   meta_stage, sync_stage);
        end
        $display("PASS: Two-stage synchronizer check - proper propagation through meta and sync stages");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wen = 1'b0;
        ren = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;

        // Wait for initial stabilization
        wait_wclk(5);
        wait_rclk(5);

        // Apply resets to start from known state
        assert_wrst();
        assert_rrst();

        // Wait for reset propagation
        wait_wclk(5);
        wait_rclk(5);

        $display("=== Starting REQ_READ_DOMAIN_CDC Tests ===");

        // Test 1: Read domain reset
        $display("Test 1: Read domain reset - checking synchronization registers cleared");
        assert_rrst();
        check_read_domain_reset();

        // Test 2: Write pointer crossing to read domain
        $display("Test 2: Write pointer crossing - checking wr_gray_sync update");
        check_write_pointer_crossing();

        // Test 3: Write pointer settled in read domain
        $display("Test 3: Write pointer settled - checking stability without write activity");
        check_write_pointer_settled();

        // Test 4: rd_gray_reg updates on read clock
        $display("Test 4: rd_gray_reg update - checking capture of read gray code");
        check_rd_gray_reg_update();

        // Test 5: Two-stage synchronizer operation
        $display("Test 5: Two-stage synchronizer - checking meta and sync stages");
        check_two_stage_synchronizer();

        $display("=== All REQ_READ_DOMAIN_CDC Tests Completed ===");
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

endmodule

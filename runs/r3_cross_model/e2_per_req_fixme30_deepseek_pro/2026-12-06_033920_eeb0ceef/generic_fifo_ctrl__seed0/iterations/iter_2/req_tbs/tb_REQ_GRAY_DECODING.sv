module tb_REQ_GRAY_DECODING;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // Pointer width (AWIDTH+1 bits to handle wrap-around)
    localparam PTR_WIDTH = AWIDTH + 1;

    // DUT signals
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
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    // Internal DUT signal probing via hierarchical paths
    logic [PTR_WIDTH-1:0] wr_ptr;
    logic [PTR_WIDTH-1:0] wr_gray;
    logic [PTR_WIDTH-1:0] rd_ptr;
    logic [PTR_WIDTH-1:0] rd_gray;
    logic [PTR_WIDTH-1:0] wr_gray_sync;
    logic [PTR_WIDTH-1:0] rd_gray_sync;
    logic [PTR_WIDTH-1:0] wck_rd_ptr;
    logic [PTR_WIDTH-1:0] rck_wr_ptr;

    assign wr_ptr      = dut.wr_ptr;
    assign wr_gray     = dut.wr_gray;
    assign rd_ptr      = dut.rd_ptr;
    assign rd_gray     = dut.rd_gray;
    assign wr_gray_sync = dut.wr_gray_sync;
    assign rd_gray_sync = dut.rd_gray_sync;
    assign wck_rd_ptr  = dut.wck_rd_ptr;
    assign rck_wr_ptr  = dut.rck_wr_ptr;

    // Test variables
    integer i;
    logic [PTR_WIDTH-1:0] test_val;
    logic [PTR_WIDTH-1:0] expected_wr_ptr;
    logic [PTR_WIDTH-1:0] expected_rd_ptr;
    logic [PTR_WIDTH-1:0] expected_wr_gray;
    logic [PTR_WIDTH-1:0] expected_rd_gray;

    // Binary-to-Gray conversion: bin ^ (bin >> 1)
    function automatic logic [PTR_WIDTH-1:0] bin_to_gray(input logic [PTR_WIDTH-1:0] bin);
        bin_to_gray = bin ^ (bin >> 1);
    endfunction

    // Gray-to-binary conversion: MSB to LSB, bit-by-bit
    function automatic logic [PTR_WIDTH-1:0] gray_to_bin(input logic [PTR_WIDTH-1:0] gray);
        logic [PTR_WIDTH-1:0] bin;
        integer k;
        bin[PTR_WIDTH-1] = gray[PTR_WIDTH-1];
        for (k = PTR_WIDTH-2; k >= 0; k--) begin
            bin[k] = bin[k+1] ^ gray[k];
        end
        return bin;
    endfunction

    // Wait for CDC synchronization (2 FF stages + margin)
    task automatic wait_sync();
        repeat(5) @(posedge rclk);
        repeat(5) @(posedge wclk);
    endtask

    // Perform a single write and update expected state
    task automatic do_write(input logic [PTR_WIDTH-1:0] wr_val);
        @(negedge wclk);
        wen = 1'b1;
        while (wfull) begin
            @(negedge wclk);
        end
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = wr_val;
        expected_wr_gray = bin_to_gray(wr_val);
        // Wait for DUT to update wr_gray after write
        repeat(2) @(posedge wclk);
    endtask

    // Perform a single read and update expected state
    task automatic do_read(input logic [PTR_WIDTH-1:0] rd_val);
        @(negedge rclk);
        ren = 1'b1;
        while (rempty) begin
            @(negedge rclk);
        end
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = rd_val;
        expected_rd_gray = bin_to_gray(rd_val);
        // Wait for DUT to update rd_gray after read
        repeat(2) @(posedge rclk);
    endtask

    // Check write pointer Gray encoding in write domain
    task automatic check_wr_gray_encoding();
        if (wr_gray !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write Gray encoding mismatch. wr_ptr=%b, expected_gray=%b, wr_gray=%b",
                   wr_ptr, expected_wr_gray, wr_gray);
        end
    endtask

    // Check read pointer Gray encoding in read domain
    task automatic check_rd_gray_encoding();
        if (rd_gray !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read Gray encoding mismatch. rd_ptr=%b, expected_gray=%b, rd_gray=%b",
                   rd_ptr, expected_rd_gray, rd_gray);
        end
    endtask

    // Check write Gray-to-binary conversion in read domain
    task automatic check_wr_gray_to_bin();
        logic [PTR_WIDTH-1:0] computed_bin;
        wait_sync();
        computed_bin = gray_to_bin(wr_gray_sync);
        if (computed_bin !== rck_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write Gray-to-binary conversion mismatch. wr_gray_sync=%b, expected_bin=%b, rck_wr_ptr=%b",
                   wr_gray_sync, computed_bin, rck_wr_ptr);
        end
    endtask

    // Check read Gray-to-binary conversion in write domain
    task automatic check_rd_gray_to_bin();
        logic [PTR_WIDTH-1:0] computed_bin;
        wait_sync();
        computed_bin = gray_to_bin(rd_gray_sync);
        if (computed_bin !== wck_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read Gray-to-binary conversion mismatch. rd_gray_sync=%b, expected_bin=%b, wck_rd_ptr=%b",
                   rd_gray_sync, computed_bin, wck_rd_ptr);
        end
    endtask

    // Reset both clock domains
    task automatic apply_reset();
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wait_sync();
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        wen = 1'b0;
        ren = 1'b0;
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_wr_gray = '0;
        expected_rd_gray = '0;

        apply_reset();

        $display("=== Test REQ_GRAY_DECODING: Gray-to-Binary Conversion ===");

        // ------------------------------------------------------------
        // Test 1: write_gray_zero
        // After reset, write pointer is 0. Verify Gray encoding
        // and conversion to binary in read domain.
        // ------------------------------------------------------------
        $display("Test 1: write_gray_zero");
        expected_wr_ptr = '0;
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        check_wr_gray_encoding();
        check_wr_gray_to_bin();
        $display("  write_gray_zero PASSED");

        // ------------------------------------------------------------
        // Test 2: write_gray_nonzero
        // Write values 1 through 2^AWIDTH-1, verify Gray encoding
        // and conversion for each.
        // ------------------------------------------------------------
        $display("Test 2: write_gray_nonzero");
        for (i = 1; i < RAM_DEPTH; i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_write(test_val);
            check_wr_gray_encoding();
            check_wr_gray_to_bin();
            $display("  write_gray_nonzero value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 3: read_gray_zero
        // After reset, read pointer is 0. Verify Gray encoding
        // and conversion to binary in write domain.
        // ------------------------------------------------------------
        $display("Test 3: read_gray_zero");
        expected_rd_ptr = '0;
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        check_rd_gray_encoding();
        check_rd_gray_to_bin();
        $display("  read_gray_zero PASSED");

        // ------------------------------------------------------------
        // Test 4: read_gray_nonzero
        // Read values 1 through 2^AWIDTH-1, verify Gray encoding
        // and conversion for each.
        // ------------------------------------------------------------
        $display("Test 4: read_gray_nonzero");
        for (i = 1; i < RAM_DEPTH; i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_read(test_val);
            check_rd_gray_encoding();
            check_rd_gray_to_bin();
            $display("  read_gray_nonzero value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 5: Wrap-around write pointer
        // Advance write pointer beyond RAM_DEPTH to exercise MSB
        // toggling and wrap-around Gray code behavior.
        // ------------------------------------------------------------
        $display("Test 5: Wrap-around write pointer");
        // Fill FIFO to near full
        for (i = 0; i < RAM_DEPTH - 1; i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_write(test_val);
        end
        // Read a few items to make room
        for (i = 0; i < 3; i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_read(test_val);
        end
        // Write more to cause wrap-around (pointer MSB changes)
        for (i = RAM_DEPTH - 1; i < RAM_DEPTH + 2; i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_write(test_val);
            check_wr_gray_encoding();
            check_wr_gray_to_bin();
            $display("  Wrap-around write value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 6: Wrap-around read pointer
        // Advance read pointer beyond RAM_DEPTH to exercise MSB
        // toggling and wrap-around Gray code behavior.
        // ------------------------------------------------------------
        $display("Test 6: Wrap-around read pointer");
        for (i = 3; i < RAM_DEPTH + 2; i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_read(test_val);
            check_rd_gray_encoding();
            check_rd_gray_to_bin();
            $display("  Wrap-around read value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 7: Exhaustive Gray-to-binary conversion
        // Exercise all 2^(AWIDTH+1) pointer values for both write
        // and read domains.
        // ------------------------------------------------------------
        $display("Test 7: Exhaustive Gray-to-binary conversion check");
        apply_reset();

        // Write through all possible pointer values
        for (i = 0; i < (1 << PTR_WIDTH); i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_write(test_val);
            check_wr_gray_encoding();
            check_wr_gray_to_bin();
        end

        // Read through all possible pointer values
        for (i = 0; i < (1 << PTR_WIDTH); i++) begin
            test_val = i[PTR_WIDTH-1:0];
            do_read(test_val);
            check_rd_gray_encoding();
            check_rd_gray_to_bin();
        end

        $display("  Exhaustive check PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000;
        $fatal(1, "FAIL: [REQ_GRAY_DECODING] Simulation timeout - tests did not complete");
    end

endmodule

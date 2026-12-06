module tb_REQ_GRAY_DECODING;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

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
    // These signals are used to verify Gray-to-binary conversion
    // Pointers in write domain
    logic [AWIDTH:0] wr_ptr;
    logic [AWIDTH:0] wr_gray;
    // Pointers in read domain
    logic [AWIDTH:0] rd_ptr;
    logic [AWIDTH:0] rd_gray;
    // Synchronized Gray pointers
    logic [AWIDTH:0] wr_gray_sync;
    logic [AWIDTH:0] rd_gray_sync;
    // Converted binary pointers in opposite domains
    logic [AWIDTH:0] wck_rd_ptr;
    logic [AWIDTH:0] rck_wr_ptr;

    // Hierarchical assignments to probe internal signals
    // Write domain
    assign wr_ptr = dut.wr_ptr;
    assign wr_gray = dut.wr_gray;
    // Read domain
    assign rd_ptr = dut.rd_ptr;
    assign rd_gray = dut.rd_gray;
    // Synchronized Gray pointers
    assign wr_gray_sync = dut.wr_gray_sync;
    assign rd_gray_sync = dut.rd_gray_sync;
    // Converted binary pointers
    assign wck_rd_ptr = dut.wck_rd_ptr;
    assign rck_wr_ptr = dut.rck_wr_ptr;

    // Test control
    integer test_phase;
    integer i;
    integer j;
    integer errors;

    // Expected values
    logic [AWIDTH:0] expected_wr_ptr;
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_wr_gray;
    logic [AWIDTH:0] expected_rd_gray;
    logic [AWIDTH:0] expected_rck_wr_ptr;
    logic [AWIDTH:0] expected_wck_rd_ptr;

    // Gray-to-binary conversion function (MSB to LSB)
    function automatic logic [AWIDTH:0] gray_to_bin(input logic [AWIDTH:0] gray);
        logic [AWIDTH:0] bin;
        integer k;
        bin[AWIDTH] = gray[AWIDTH];
        for (k = AWIDTH-1; k >= 0; k--) begin
            bin[k] = bin[k+1] ^ gray[k];
        end
        return bin;
    endfunction

    // Binary-to-Gray conversion function
    function automatic logic [AWIDTH:0] bin_to_gray(input logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Task to wait for synchronization (2 flip-flop stages + margin)
    task automatic wait_sync();
        repeat(5) @(posedge rclk);
        repeat(5) @(posedge wclk);
    endtask

    // Task to perform write operation
    task automatic do_write(input logic [AWIDTH:0] wr_val);
        @(negedge wclk);
        wen = 1'b1;
        // Wait until not full
        while (wfull) begin
            @(negedge wclk);
        end
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = wr_val;
        expected_wr_gray = bin_to_gray(wr_val);
    endtask

    // Task to perform read operation
    task automatic do_read(input logic [AWIDTH:0] rd_val);
        @(negedge rclk);
        ren = 1'b1;
        // Wait until not empty
        while (rempty) begin
            @(negedge rclk);
        end
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = rd_val;
        expected_rd_gray = bin_to_gray(rd_val);
    endtask

    // Task to check write Gray-to-binary conversion in read domain
    task automatic check_wr_gray_to_bin();
        logic [AWIDTH:0] computed_bin;
        // Wait for synchronization to propagate
        wait_sync();
        // Read the synchronized Gray code
        computed_bin = gray_to_bin(wr_gray_sync);
        // Check against DUT's converted value
        if (computed_bin !== rck_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write Gray-to-binary conversion mismatch. wr_gray_sync=%b, expected_bin=%b, rck_wr_ptr=%b",
                   wr_gray_sync, computed_bin, rck_wr_ptr);
        end
    endtask

    // Task to check read Gray-to-binary conversion in write domain
    task automatic check_rd_gray_to_bin();
        logic [AWIDTH:0] computed_bin;
        // Wait for synchronization to propagate
        wait_sync();
        // Read the synchronized Gray code
        computed_bin = gray_to_bin(rd_gray_sync);
        // Check against DUT's converted value
        if (computed_bin !== wck_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read Gray-to-binary conversion mismatch. rd_gray_sync=%b, expected_bin=%b, wck_rd_ptr=%b",
                   rd_gray_sync, computed_bin, wck_rd_ptr);
        end
    endtask

    // Task to verify write pointer Gray encoding
    task automatic check_wr_gray_encoding();
        if (wr_gray !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write Gray encoding mismatch. wr_ptr=%b, expected_gray=%b, wr_gray=%b",
                   wr_ptr, expected_wr_gray, wr_gray);
        end
    endtask

    // Task to verify read pointer Gray encoding
    task automatic check_rd_gray_encoding();
        if (rd_gray !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read Gray encoding mismatch. rd_ptr=%b, expected_gray=%b, rd_gray=%b",
                   rd_ptr, expected_rd_gray, rd_gray);
        end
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
        errors = 0;
        test_phase = 0;

        // Apply reset
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);

        // Wait for initial synchronization
        wait_sync();

        $display("=== Test REQ_GRAY_DECODING: Gray-to-Binary Conversion ===");

        // ------------------------------------------------------------
        // Test 1: write_gray_zero
        // Verify that when write pointer is zero, Gray encoding and
        // conversion to binary in read domain are correct.
        // ------------------------------------------------------------
        $display("Test 1: write_gray_zero");
        // After reset, write pointer should be 0
        expected_wr_ptr = '0;
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        check_wr_gray_encoding();
        check_wr_gray_to_bin();
        $display("  write_gray_zero PASSED");

        // ------------------------------------------------------------
        // Test 2: write_gray_nonzero
        // Write several values to advance write pointer, then verify
        // Gray encoding and conversion for each non-zero value.
        // ------------------------------------------------------------
        $display("Test 2: write_gray_nonzero");
        for (i = 1; i < (1 << AWIDTH); i++) begin
            // Write one item
            do_write(i[AWIDTH:0]);
            // Check Gray encoding in write domain
            check_wr_gray_encoding();
            // Check Gray-to-binary conversion in read domain
            check_wr_gray_to_bin();
            $display("  write_gray_nonzero value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 3: read_gray_zero
        // Verify that when read pointer is zero, Gray encoding and
        // conversion to binary in write domain are correct.
        // ------------------------------------------------------------
        $display("Test 3: read_gray_zero");
        // After reset, read pointer should be 0
        expected_rd_ptr = '0;
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        check_rd_gray_encoding();
        check_rd_gray_to_bin();
        $display("  read_gray_zero PASSED");

        // ------------------------------------------------------------
        // Test 4: read_gray_nonzero
        // Read several values to advance read pointer, then verify
        // Gray encoding and conversion for each non-zero value.
        // ------------------------------------------------------------
        $display("Test 4: read_gray_nonzero");
        for (i = 1; i < (1 << AWIDTH); i++) begin
            // Read one item
            do_read(i[AWIDTH:0]);
            // Check Gray encoding in read domain
            check_rd_gray_encoding();
            // Check Gray-to-binary conversion in write domain
            check_rd_gray_to_bin();
            $display("  read_gray_nonzero value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 5: Wrap-around scenarios
        // Verify Gray-to-binary conversion works correctly when
        // pointers wrap around (MSB changes).
        // ------------------------------------------------------------
        $display("Test 5: Wrap-around write pointer");
        // Fill FIFO to near full, then read some to allow more writes
        // Write up to depth-1
        for (i = 0; i < RAM_DEPTH-1; i++) begin
            do_write(i[AWIDTH:0]);
        end
        // Read a few items
        for (i = 0; i < 3; i++) begin
            do_read(i[AWIDTH:0]);
        end
        // Now write more to cause wrap-around
        for (i = RAM_DEPTH-1; i < RAM_DEPTH+2; i++) begin
            do_write(i[AWIDTH:0]);
            check_wr_gray_encoding();
            check_wr_gray_to_bin();
            $display("  Wrap-around write value=%0d PASSED", i);
        end

        $display("Test 6: Wrap-around read pointer");
        // Read remaining items to cause read pointer wrap-around
        for (i = 3; i < RAM_DEPTH+2; i++) begin
            do_read(i[AWIDTH:0]);
            check_rd_gray_encoding();
            check_rd_gray_to_bin();
            $display("  Wrap-around read value=%0d PASSED", i);
        end

        // ------------------------------------------------------------
        // Test 7: All possible Gray code values
        // Exhaustively verify Gray-to-binary conversion for all
        // possible pointer values (0 to 2^(AWIDTH+1)-1).
        // ------------------------------------------------------------
        $display("Test 7: Exhaustive Gray-to-binary conversion check");
        // We need to set write pointer to all possible values and check
        // conversion. We'll do this by writing and reading through
        // all states.
        // Reset to start fresh
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wait_sync();

        // Write through all possible pointer values
        for (i = 0; i < (1 << (AWIDTH+1)); i++) begin
            do_write(i[AWIDTH:0]);
            check_wr_gray_encoding();
            check_wr_gray_to_bin();
        end

        // Read through all possible pointer values
        for (i = 0; i < (1 << (AWIDTH+1)); i++) begin
            do_read(i[AWIDTH:0]);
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
        #1000000;
        $fatal(1, "FAIL: [REQ_GRAY_DECODING] Simulation timeout - tests did not complete");
    end

endmodule

`timescale 1ns/1ps

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;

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

    // Helper function: binary to gray conversion
    function automatic logic [AWIDTH:0] bin2gray(input logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Helper function: gray to binary conversion (MSB to LSB)
    function automatic logic [AWIDTH:0] gray2bin(input logic [AWIDTH:0] gray);
        logic [AWIDTH:0] bin;
        integer i;
        bin[AWIDTH] = gray[AWIDTH];
        for (i = AWIDTH-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Task: reset both domains
    task automatic reset_all();
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        wen = 1'b0;
        ren = 1'b0;
        @(negedge wclk);
        @(negedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(negedge wclk);
        @(negedge rclk);
    endtask

    // Task: write a single word
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
    endtask

    // Task: read a single word
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
    endtask

    // Task: wait for synchronization (allow several clock cycles)
    task automatic wait_sync();
        repeat(10) @(negedge wclk);
        repeat(10) @(negedge rclk);
    endtask

    // Test: write_gray_zero
    task automatic test_write_gray_zero();
        logic [AWIDTH:0] expected_wr_ptr;
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_rck_wr_ptr;

        $display("Running test_write_gray_zero...");
        reset_all();

        // After reset, write pointer should be 0
        expected_wr_ptr = '0;
        expected_wr_gray = bin2gray(expected_wr_ptr);
        expected_rck_wr_ptr = gray2bin(expected_wr_gray);

        // Wait for synchronization
        wait_sync();

        // Check that the synchronized write pointer in read domain is 0
        // We can indirectly verify by checking that rempty is asserted (FIFO empty)
        if (rempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: Expected rempty=1 after reset, got %b", rempty); end
        end

        // Write one word to advance write pointer
        do_write();
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_wr_gray = bin2gray(expected_wr_ptr);
        expected_rck_wr_ptr = gray2bin(expected_wr_gray);

        // Wait for synchronization
        wait_sync();

        // After write, FIFO should not be empty
        if (rempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: Expected rempty=0 after write, got %b", rempty); end
        end

        // Read the word to return to empty state
        do_read();
        wait_sync();

        // Now write pointer should be 1, but read pointer also 1, so empty
        if (rempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: Expected rempty=1 after read, got %b", rempty); end
        end

        $display("test_write_gray_zero PASSED");
    endtask

    // Test: write_gray_nonzero
    task automatic test_write_gray_nonzero();
        logic [AWIDTH:0] expected_wr_ptr;
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_rck_wr_ptr;
        integer i;

        $display("Running test_write_gray_nonzero...");
        reset_all();
        wait_sync();

        // Write multiple words to advance write pointer to various non-zero values
        for (i = 0; i < 5; i++) begin
            do_write();
            expected_wr_ptr = i + 1;
            expected_wr_gray = bin2gray(expected_wr_ptr);
            expected_rck_wr_ptr = gray2bin(expected_wr_gray);
        end

        wait_sync();

        // FIFO should not be empty (5 words written, 0 read)
        if (rempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: Expected rempty=0 after 5 writes, got %b", rempty); end
        end

        // Read all words back
        for (i = 0; i < 5; i++) begin
            do_read();
        end

        wait_sync();

        // FIFO should be empty again
        if (rempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: Expected rempty=1 after reading all words, got %b", rempty); end
        end

        // Test wrap-around: fill FIFO completely
        reset_all();
        wait_sync();

        // Write RAM_DEPTH words to fill FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
        end

        wait_sync();

        // FIFO should be full
        if (wfull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: Expected wfull=1 after filling FIFO, got %b", wfull); end
        end

        // Read one word
        do_read();
        wait_sync();

        // Write one more word (wrap-around)
        do_write();
        wait_sync();

        // FIFO should be full again
        if (wfull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: Expected wfull=1 after wrap-around write, got %b", wfull); end
        end

        $display("test_write_gray_nonzero PASSED");
    endtask

    // Test: read_gray_zero
    task automatic test_read_gray_zero();
        logic [AWIDTH:0] expected_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        logic [AWIDTH:0] expected_wck_rd_ptr;

        $display("Running test_read_gray_zero...");
        reset_all();
        wait_sync();

        // After reset, read pointer should be 0
        expected_rd_ptr = '0;
        expected_rd_gray = bin2gray(expected_rd_ptr);
        expected_wck_rd_ptr = gray2bin(expected_rd_gray);

        // Check that wfull is not asserted (FIFO empty, not full)
        if (wfull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero: Expected wfull=0 after reset, got %b", wfull); end
        end

        // Write one word
        do_write();
        wait_sync();

        // Read one word to advance read pointer
        do_read();
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_rd_gray = bin2gray(expected_rd_ptr);
        expected_wck_rd_ptr = gray2bin(expected_rd_gray);

        wait_sync();

        // After read, FIFO should be empty
        if (rempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero: Expected rempty=1 after read, got %b", rempty); end
        end

        $display("test_read_gray_zero PASSED");
    endtask

    // Test: read_gray_nonzero
    task automatic test_read_gray_nonzero();
        logic [AWIDTH:0] expected_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        logic [AWIDTH:0] expected_wck_rd_ptr;
        integer i;

        $display("Running test_read_gray_nonzero...");
        reset_all();
        wait_sync();

        // Write multiple words
        for (i = 0; i < 3; i++) begin
            do_write();
        end

        wait_sync();

        // Read multiple words to advance read pointer to non-zero values
        for (i = 0; i < 2; i++) begin
            do_read();
            expected_rd_ptr = i + 1;
            expected_rd_gray = bin2gray(expected_rd_ptr);
            expected_wck_rd_ptr = gray2bin(expected_rd_gray);
        end

        wait_sync();

        // FIFO should not be empty (3 written, 2 read)
        if (rempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: Expected rempty=0 after partial reads, got %b", rempty); end
        end

        // Read remaining word
        do_read();
        wait_sync();

        // FIFO should be empty
        if (rempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: Expected rempty=1 after reading all words, got %b", rempty); end
        end

        // Test wrap-around for read pointer
        reset_all();
        wait_sync();

        // Fill FIFO completely
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
        end

        wait_sync();

        // Read all words to wrap read pointer around
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_read();
        end

        wait_sync();

        // FIFO should be empty
        if (rempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: Expected rempty=1 after reading all words (wrap-around), got %b", rempty); end
        end

        // Write one more word
        do_write();
        wait_sync();

        // FIFO should not be empty
        if (rempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: Expected rempty=0 after write following wrap-around, got %b", rempty); end
        end

        $display("test_read_gray_nonzero PASSED");
    endtask

    // Main test sequence
    initial begin
        // Initialize clocks
        wclk = 1'b0;
        rclk = 1'b0;

        // Run all tests
        test_write_gray_zero();
        test_write_gray_nonzero();
        test_read_gray_zero();
        test_read_gray_nonzero();

        $display("PASS: [REQ_GRAY_DECODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
    logic              wclk;
    logic              wrst_n;
    logic              wen;
    logic              wfull;
    logic              walmost_full;
    logic              mem_wen;
    logic [AWIDTH:0]   mem_waddr;
    logic              rclk;
    logic              rrst_n;
    logic              ren;
    logic              rempty;
    logic              ralmost_empty;
    logic              mem_ren;
    logic [AWIDTH:0]   mem_raddr;

    // Testbench state
    integer            write_count;
    integer            read_count;
    integer            fifo_level;
    integer            i;

    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH             (AWIDTH),
        .RAM_DEPTH          (RAM_DEPTH),
        .EARLY_READ         (EARLY_READ),
        .CLOCK_CROSSING     (CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH (ALMOST_FULL_THRESH)
    ) dut (
        .wclk          (wclk),
        .wrst_n        (wrst_n),
        .wen           (wen),
        .wfull         (wfull),
        .walmost_full  (walmost_full),
        .mem_wen       (mem_wen),
        .mem_waddr     (mem_waddr),
        .rclk          (rclk),
        .rrst_n        (rrst_n),
        .ren           (ren),
        .rempty        (rempty),
        .ralmost_empty (ralmost_empty),
        .mem_ren       (mem_ren),
        .mem_raddr     (mem_raddr)
    );

    // Task to perform write reset
    task automatic wreset();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task to perform read reset
    task automatic rreset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task to write one word into the FIFO
    task automatic write_word();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        write_count = write_count + 1;
        fifo_level  = fifo_level + 1;
    endtask

    // Task to read one word from the FIFO
    task automatic read_word();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        read_count = read_count + 1;
        fifo_level  = fifo_level - 1;
    endtask

    // Task to wait for synchronization across clock domains
    task automatic wait_sync();
        repeat(10) @(posedge rclk);
    endtask

    // Task to check rempty and ralmost_empty against expected level
    task automatic check_read_status(input integer level);
        logic expected_rempty;
        logic expected_ralmost_empty;

        expected_rempty = (level == 0) ? 1'b1 : 1'b0;
        expected_ralmost_empty = (level <= ALMOST_EMPTY_THRESH) ? 1'b1 : 1'b0;

        if (rempty !== expected_rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] rempty mismatch: level=%0d, expected=%0b, got=%0b",
                   level, expected_rempty, rempty); end
        end

        if (ralmost_empty !== expected_ralmost_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty mismatch: level=%0d, expected=%0b, got=%0b",
                   level, expected_ralmost_empty, ralmost_empty); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk   = 1'b0;
        rclk   = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen    = 1'b0;
        ren    = 1'b0;
        write_count = 0;
        read_count  = 0;
        fifo_level  = 0;

        // Apply resets
        fork
            wreset();
            rreset();
        join

        // Wait for synchronization after reset
        wait_sync();

        // ------------------------------------------------------------
        // Scenario 1: fifo_empty
        // FIFO is empty after reset. Check rempty and ralmost_empty.
        // ------------------------------------------------------------
        $display("Checking fifo_empty scenario...");
        check_read_status(0);

        // ------------------------------------------------------------
        // Scenario 2: fifo_not_empty
        // Write one word, then check that rempty deasserts and
        // ralmost_empty remains asserted (since level=1 <= threshold=1).
        // ------------------------------------------------------------
        $display("Checking fifo_not_empty scenario...");
        write_word();
        wait_sync();
        check_read_status(1);

        // ------------------------------------------------------------
        // Scenario 3: almost_empty_boundary
        // Write a second word so level=2 > threshold=1.
        // ralmost_empty should deassert.
        // ------------------------------------------------------------
        $display("Checking almost_empty_boundary scenario...");
        write_word();
        wait_sync();
        check_read_status(2);

        // ------------------------------------------------------------
        // Scenario 4: above_almost_empty
        // Fill FIFO to a higher level (e.g., 4) and verify
        // ralmost_empty remains deasserted.
        // ------------------------------------------------------------
        $display("Checking above_almost_empty scenario...");
        // Write two more words to reach level 4
        write_word();
        write_word();
        wait_sync();
        check_read_status(4);

        // ------------------------------------------------------------
        // Additional corner: Read back down to almost_empty boundary
        // Read two words: level goes 4 -> 3 -> 2
        // At level 2, ralmost_empty should still be deasserted.
        // ------------------------------------------------------------
        $display("Checking read down to almost_empty boundary...");
        read_word();
        wait_sync();
        check_read_status(3);

        read_word();
        wait_sync();
        check_read_status(2);

        // ------------------------------------------------------------
        // Read down to level 1 (almost_empty threshold)
        // ralmost_empty should assert again.
        // ------------------------------------------------------------
        $display("Checking read down to almost_empty threshold...");
        read_word();
        wait_sync();
        check_read_status(1);

        // ------------------------------------------------------------
        // Read down to empty (level 0)
        // rempty should assert, ralmost_empty should remain asserted.
        // ------------------------------------------------------------
        $display("Checking read down to empty...");
        read_word();
        wait_sync();
        check_read_status(0);

        // ------------------------------------------------------------
        // Additional corner: Attempt read when empty
        // Verify rempty stays asserted and ralmost_empty stays asserted.
        // ------------------------------------------------------------
        $display("Checking read when empty...");
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        wait_sync();
        check_read_status(0);

        // All checks passed
        $display("PASS: [REQ_READ_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_GRAY_DECODING.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

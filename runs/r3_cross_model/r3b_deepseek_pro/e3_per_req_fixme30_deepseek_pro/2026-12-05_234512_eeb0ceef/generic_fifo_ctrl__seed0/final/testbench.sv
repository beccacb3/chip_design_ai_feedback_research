`timescale 1ns/1ps

// ===== Requirement Group: REQ_GRAY_ENCODING =====
module tb_REQ_GRAY_ENCODING;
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

    // Expected Gray code function
    function automatic logic [AWIDTH:0] binary_to_gray(input logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Task to reset both domains
    task automatic reset_all;
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write;
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
    endtask

    // Task to perform a read operation
    task automatic do_read;
        @(negedge rclk);
        ren = 1;
        @(negedge rclk);
        ren = 0;
    endtask

    // Task to wait for synchronization
    task automatic wait_sync;
        repeat(10) @(posedge wclk);
        repeat(10) @(posedge rclk);
    endtask

    // Check write pointer Gray encoding
    task automatic check_write_gray(input logic [AWIDTH:0] expected_bin);
        logic [AWIDTH:0] expected_gray;
        logic [AWIDTH:0] actual_gray;
        expected_gray = binary_to_gray(expected_bin);
        // Access internal signals via hierarchical path
        actual_gray = dut.wr_gray;
        if (actual_gray !== expected_gray) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch. Expected: %b, Actual: %b",
                   expected_gray, actual_gray); end
        end
    endtask

    // Check read pointer Gray encoding
    task automatic check_read_gray(input logic [AWIDTH:0] expected_bin);
        logic [AWIDTH:0] expected_gray;
        logic [AWIDTH:0] actual_gray;
        expected_gray = binary_to_gray(expected_bin);
        actual_gray = dut.rd_gray;
        if (actual_gray !== expected_gray) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch. Expected: %b, Actual: %b",
                   expected_gray, actual_gray); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_all();

        // Test 1: Write pointer zero after reset
        $display("Test 1: Write pointer zero after reset");
        check_write_gray(0);
        $display("  PASSED");

        // Test 2: Read pointer zero after reset
        $display("Test 2: Read pointer zero after reset");
        check_read_gray(0);
        $display("  PASSED");

        // Test 3: Write pointer non-zero values
        $display("Test 3: Write pointer non-zero values");
        for (int i = 1; i <= 8; i++) begin
            do_write();
            wait_sync();
            check_write_gray(i);
            $display("  Write pointer %0d: PASSED", i);
        end
        $display("  All write pointer non-zero tests PASSED");

        // Reset again to test read pointer non-zero
        reset_all();

        // First write some data so we can read
        for (int i = 0; i < 4; i++) begin
            do_write();
        end
        wait_sync();

        // Test 4: Read pointer non-zero values
        $display("Test 4: Read pointer non-zero values");
        for (int i = 1; i <= 4; i++) begin
            do_read();
            wait_sync();
            check_read_gray(i);
            $display("  Read pointer %0d: PASSED", i);
        end
        $display("  All read pointer non-zero tests PASSED");

        // Test 5: Write pointer wrap-around
        $display("Test 5: Write pointer wrap-around");
        reset_all();
        // Fill FIFO to near full
        for (int i = 0; i < 7; i++) begin
            do_write();
        end
        wait_sync();
        check_write_gray(7);
        $display("  Write pointer 7: PASSED");

        // Read one to make room
        do_read();
        wait_sync();

        // Write one more to wrap
        do_write();
        wait_sync();
        check_write_gray(8);
        $display("  Write pointer 8 (wrap): PASSED");

        // Test 6: Read pointer wrap-around
        $display("Test 6: Read pointer wrap-around");
        reset_all();
        // Write 8 items
        for (int i = 0; i < 8; i++) begin
            do_write();
        end
        wait_sync();

        // Read 7 items
        for (int i = 0; i < 7; i++) begin
            do_read();
        end
        wait_sync();
        check_read_gray(7);
        $display("  Read pointer 7: PASSED");

        // Write one to make room for read wrap
        do_write();
        wait_sync();

        // Read one more to wrap
        do_read();
        wait_sync();
        check_read_gray(8);
        $display("  Read pointer 8 (wrap): PASSED");

        $display("PASS: [REQ_GRAY_ENCODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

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

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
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

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH             (AWIDTH),
        .RAM_DEPTH          (RAM_DEPTH),
        .EARLY_READ         (EARLY_READ),
        .CLOCK_CROSSING     (CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH (ALMOST_FULL_THRESH)
    ) dut (
        .wclk         (wclk),
        .wrst_n       (wrst_n),
        .wen          (wen),
        .wfull        (wfull),
        .walmost_full (walmost_full),
        .mem_wen      (mem_wen),
        .mem_waddr    (mem_waddr),
        .rclk         (rclk),
        .rrst_n       (rrst_n),
        .ren          (ren),
        .rempty       (rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren      (mem_ren),
        .mem_raddr    (mem_raddr)
    );

    // Clock generation
    // Write clock: period 10ns
    always #5 wclk = ~wclk;
    // Read clock: period 8ns (slightly different to exercise CDC)
    always #4 rclk = ~rclk;

    // Internal DUT signal probing via hierarchical paths
    // These are used for verification only
    // Write domain synchronization registers
    logic [AWIDTH:0] dut_wr_gray_reg;
    logic [AWIDTH:0] dut_rd_gray_meta;
    logic [AWIDTH:0] dut_rd_gray_sync;
    // Write pointer
    logic [AWIDTH:0] dut_wr_ptr;
    // Read pointer
    logic [AWIDTH:0] dut_rd_ptr;
    // Read domain Gray code
    logic [AWIDTH:0] dut_rd_gray;

    // Assign hierarchical references
    assign dut_wr_gray_reg = dut.wr_gray_reg;
    assign dut_rd_gray_meta = dut.rd_gray_meta;
    assign dut_rd_gray_sync = dut.rd_gray_sync;
    assign dut_wr_ptr = dut.wr_ptr;
    assign dut_rd_ptr = dut.rd_ptr;
    assign dut_rd_gray = dut.rd_gray;

    // Task to initialize all signals
    task automatic init_signals();
        wclk = 0;
        wrst_n = 0;
        wen = 0;
        rclk = 0;
        rrst_n = 0;
        ren = 0;
    endtask

    // Task to apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 0;
        @(negedge rclk);
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1;
        @(negedge rclk);
        ren = 0;
    endtask

    // Task to wait for specified number of write clock cycles
    task automatic wait_wclk(int cycles);
        repeat (cycles) @(negedge wclk);
    endtask

    // Task to wait for specified number of read clock cycles
    task automatic wait_rclk(int cycles);
        repeat (cycles) @(negedge rclk);
    endtask

    // Function to convert binary to Gray code
    function automatic logic [AWIDTH:0] bin2gray(logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Main test sequence
    initial begin
        // Declare all local variables at the beginning
        logic [AWIDTH:0] expected_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        logic [AWIDTH:0] new_rd_ptr;
        logic [AWIDTH:0] new_rd_gray;
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] settled_rd_ptr;
        logic [AWIDTH:0] settled_rd_gray;
        logic [AWIDTH:0] settled_wr_gray;
        logic [AWIDTH:0] current_rd_ptr;
        logic [AWIDTH:0] current_rd_gray;
        int i;

        // Initialize
        init_signals();

        // Wait for initial stabilization
        wait_wclk(5);
        wait_rclk(5);

        // ============================================
        // Test 1: write_domain_reset
        // Verify that when write reset is asserted, the write domain
        // synchronization registers are cleared to zero
        // ============================================
        $display("Test 1: write_domain_reset");

        // First, perform some operations to set non-zero values
        // Release resets
        wrst_n = 1;
        rrst_n = 1;
        wait_wclk(2);
        wait_rclk(2);

        // Perform a few writes to advance write pointer
        repeat (3) do_write();
        wait_wclk(2);

        // Perform a few reads to advance read pointer
        repeat (2) do_read();
        wait_rclk(2);
        wait_wclk(5); // Allow CDC synchronization to propagate

        // Now assert write reset
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk); // Wait for reset to take effect

        // Check that write domain synchronization registers are zero
        if (dut_wr_gray_reg !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: wr_gray_reg not cleared. Expected 0, got %0d", dut_wr_gray_reg); end
        end
        if (dut_rd_gray_meta !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: rd_gray_meta not cleared. Expected 0, got %0d", dut_rd_gray_meta); end
        end
        if (dut_rd_gray_sync !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: rd_gray_sync not cleared. Expected 0, got %0d", dut_rd_gray_sync); end
        end

        $display("Test 1 PASSED: write_domain_reset");

        // Release write reset
        @(negedge wclk);
        wrst_n = 1;
        wait_wclk(3);

        // ============================================
        // Test 2: read_pointer_crossing
        // Verify that when read pointer changes, the new value
        // propagates through the two-stage synchronizer in the write domain
        // ============================================
        $display("Test 2: read_pointer_crossing");

        // Ensure both domains are out of reset
        wrst_n = 1;
        rrst_n = 1;
        wait_wclk(5);
        wait_rclk(5);

        // Record current read pointer and its Gray code
        @(negedge rclk);
        expected_rd_ptr = dut_rd_ptr;
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Perform a read to advance the read pointer
        do_read();
        wait_rclk(2);

        // Get the new read pointer and its Gray code
        @(negedge rclk);
        new_rd_ptr = dut_rd_ptr;
        new_rd_gray = bin2gray(new_rd_ptr);

        // Verify read pointer actually changed
        if (new_rd_ptr == expected_rd_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: Read pointer did not advance after read operation"); end
        end

        // Wait for the new read Gray code to propagate through the two-stage synchronizer
        // Stage 1: rd_gray_meta should capture rd_gray after some wclk cycles
        // Stage 2: rd_gray_sync should capture rd_gray_meta after one more wclk cycle
        wait_wclk(10); // Allow sufficient time for synchronization

        // Check that rd_gray_sync eventually matches the new read Gray code
        // The synchronization delay is at least 2 wclk cycles
        // We'll check after waiting
        if (dut_rd_gray_sync !== new_rd_gray) begin
            // It's possible that synchronization hasn't completed yet
            // Wait a bit more and check again
            wait_wclk(5);
            if (dut_rd_gray_sync !== new_rd_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: rd_gray_sync did not capture new read Gray code. Expected %0d, got %0d",
                       new_rd_gray, dut_rd_gray_sync); end
            end
        end

        // Also verify that wr_gray_reg captures the current write Gray code
        expected_wr_gray = bin2gray(dut_wr_ptr);
        if (dut_wr_gray_reg !== expected_wr_gray) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: wr_gray_reg does not match write pointer Gray code. Expected %0d, got %0d",
                   expected_wr_gray, dut_wr_gray_reg); end
        end

        $display("Test 2 PASSED: read_pointer_crossing");

        // ============================================
        // Test 3: read_pointer_settled
        // Verify that when read pointer is stable, the synchronized value
        // in the write domain remains stable and correct
        // ============================================
        $display("Test 3: read_pointer_settled");

        // Stop read operations and let the read pointer settle
        ren = 0;
        wait_rclk(5);

        // Record the current read pointer and its Gray code
        @(negedge rclk);
        settled_rd_ptr = dut_rd_ptr;
        settled_rd_gray = bin2gray(settled_rd_ptr);

        // Wait for synchronization to complete
        wait_wclk(10);

        // Check that rd_gray_sync is stable and correct
        if (dut_rd_gray_sync !== settled_rd_gray) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync does not match settled read Gray code. Expected %0d, got %0d",
                   settled_rd_gray, dut_rd_gray_sync); end
        end

        // Wait more cycles and verify it remains stable
        for (i = 0; i < 5; i++) begin
            @(negedge wclk);
            if (dut_rd_gray_sync !== settled_rd_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync changed while read pointer is stable. Expected %0d, got %0d at cycle %0d",
                       settled_rd_gray, dut_rd_gray_sync, i); end
            end
        end

        // Also verify wr_gray_reg remains correct
        settled_wr_gray = bin2gray(dut_wr_ptr);
        if (dut_wr_gray_reg !== settled_wr_gray) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: wr_gray_reg does not match write pointer Gray code. Expected %0d, got %0d",
                   settled_wr_gray, dut_wr_gray_reg); end
        end

        $display("Test 3 PASSED: read_pointer_settled");

        // ============================================
        // Additional verification: Multiple read pointer changes
        // Verify synchronization tracks multiple sequential changes
        // ============================================
        $display("Test 4: Multiple read pointer changes");

        // Perform several reads to advance the read pointer multiple times
        for (i = 0; i < 3; i++) begin
            do_read();
            wait_rclk(2);

            // Get the new read pointer Gray code
            @(negedge rclk);
            current_rd_ptr = dut_rd_ptr;
            current_rd_gray = bin2gray(current_rd_ptr);

            // Wait for synchronization
            wait_wclk(10);

            // Check that rd_gray_sync eventually matches
            if (dut_rd_gray_sync !== current_rd_gray) begin
                wait_wclk(5);
                if (dut_rd_gray_sync !== current_rd_gray) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Multiple changes: rd_gray_sync did not track read pointer change %0d. Expected %0d, got %0d",
                           i, current_rd_gray, dut_rd_gray_sync); end
                end
            end
        end

        $display("Test 4 PASSED: Multiple read pointer changes");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;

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
    always #5 wclk = ~wclk;
    always #5 rclk = ~rclk;

    // Expected state tracking
    int unsigned write_count;
    int unsigned read_count;

    // Task to reset both clock domains
    task automatic reset_all();
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        write_count = 0;
        read_count = 0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(posedge wclk);
        wen = 1;
        @(posedge wclk);
        wen = 0;
        write_count++;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren = 1;
        @(posedge rclk);
        ren = 0;
        read_count++;
    endtask

    // Task to wait for CDC synchronization (write domain sees updated read ptr)
    task automatic wait_sync();
        repeat(10) @(posedge wclk);
        repeat(10) @(posedge rclk);
    endtask

    // Compute expected write-domain level based on synchronized pointers
    function automatic int unsigned expected_wck_level();
        int unsigned level;
        level = write_count - read_count;
        if (level > RAM_DEPTH)
            level = RAM_DEPTH;
        return level;
    endfunction

    // Task to check wfull and walmost_full against expected level
    task automatic check_write_status();
        int unsigned exp_level;
        logic expected_full;
        logic expected_almost_full;

        // Wait for CDC synchronization to propagate
        wait_sync();

        exp_level = expected_wck_level();

        expected_full = (exp_level == RAM_DEPTH) ? 1'b1 : 1'b0;
        expected_almost_full = (exp_level >= (RAM_DEPTH - ALMOST_FULL_THRESH)) ? 1'b1 : 1'b0;

        if (wfull !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull mismatch: expected %b, got %b (exp_level=%0d, writes=%0d, reads=%0d)",
                   expected_full, wfull, exp_level, write_count, read_count); end
        end

        if (walmost_full !== expected_almost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full mismatch: expected %b, got %b (exp_level=%0d, writes=%0d, reads=%0d)",
                   expected_almost_full, walmost_full, exp_level, write_count, read_count); end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE_STATUS tests...");

        // Initialize
        reset_all();

        // Check initial state after reset (FIFO empty)
        check_write_status();

        // ============================================
        // Scenario: fifo_not_full
        // Fill FIFO partially and verify wfull=0
        // ============================================
        $display("Test: fifo_not_full");
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            do_write();
            check_write_status();
        end

        // ============================================
        // Scenario: fifo_full
        // Fill FIFO completely and verify wfull=1
        // ============================================
        $display("Test: fifo_full");
        do_write(); // This should make FIFO full
        check_write_status();

        // Verify that wfull prevents further writes (mem_wen should be 0)
        @(posedge wclk);
        wen = 1;
        @(posedge wclk);
        wen = 0;
        wait_sync();
        if (mem_wen !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen should be 0 when FIFO is full"); end
        end

        // ============================================
        // Scenario: almost_full_boundary
        // Drain FIFO completely, then fill to exact
        // almost_full boundary and verify walmost_full=1
        // ============================================
        $display("Test: almost_full_boundary");

        // Drain the FIFO completely
        while (read_count < write_count) begin
            do_read();
        end
        wait_sync();
        check_write_status();

        // Verify FIFO is empty
        if (expected_wck_level() != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be empty before almost_full boundary test, level=%0d",
                   expected_wck_level()); end
        end

        // Fill until level == RAM_DEPTH - ALMOST_FULL_THRESH
        // ALMOST_FULL_THRESH = RAM_DEPTH - 2, so boundary = 2
        while (expected_wck_level() < (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
            do_write();
            wait_sync();
            check_write_status();
        end

        // At this point, level should be exactly RAM_DEPTH - ALMOST_FULL_THRESH
        if (expected_wck_level() != (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Unexpected level at almost_full boundary: %0d",
                   expected_wck_level()); end
        end

        // walmost_full should be asserted at the boundary
        if (walmost_full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full should be 1 at almost_full boundary, got %b",
                   walmost_full); end
        end

        // ============================================
        // Scenario: below_almost_full
        // Read one entry to drop below almost_full threshold
        // and verify walmost_full deasserts
        // ============================================
        $display("Test: below_almost_full");

        do_read();
        wait_sync();
        check_write_status();

        // Verify level is below threshold
        if (expected_wck_level() >= (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Level should be below almost_full threshold after read, level=%0d",
                   expected_wck_level()); end
        end

        // walmost_full should be deasserted
        if (walmost_full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full should be 0 below almost_full threshold, got %b",
                   walmost_full); end
        end

        // ============================================
        // Additional verification: refill to full
        // ============================================
        $display("Test: refill to full");
        while (expected_wck_level() < RAM_DEPTH) begin
            do_write();
            wait_sync();
            check_write_status();
        end

        // Final check at full
        if (expected_wck_level() != RAM_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be full, level=%0d",
                   expected_wck_level()); end
        end
        check_write_status();

        $display("PASS: [REQ_WRITE_STATUS]");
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
    tb_REQ_GRAY_ENCODING u_REQ_GRAY_ENCODING();
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();
    tb_REQ_WRITE_DOMAIN_CDC u_REQ_WRITE_DOMAIN_CDC();
    tb_REQ_WRITE_STATUS u_REQ_WRITE_STATUS();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_GRAY_ENCODING.__req_done && u_REQ_GRAY_DECODING.__req_done && u_REQ_WRITE_DOMAIN_CDC.__req_done && u_REQ_WRITE_STATUS.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

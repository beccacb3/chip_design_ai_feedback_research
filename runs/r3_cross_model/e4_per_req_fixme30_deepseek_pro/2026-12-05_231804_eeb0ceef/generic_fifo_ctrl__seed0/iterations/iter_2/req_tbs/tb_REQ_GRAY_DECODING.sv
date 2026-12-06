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
        @(posedge wclk);
        @(posedge rclk);
    endtask

    // Task: write one word
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
    endtask

    // Task: read one word
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
    endtask

    // Task: wait for write pointer to synchronize to read domain
    task automatic wait_write_sync();
        repeat(4) @(posedge rclk);
    endtask

    // Task: wait for read pointer to synchronize to write domain
    task automatic wait_read_sync();
        repeat(4) @(posedge wclk);
    endtask

    // Test: write_gray_zero
    // Verifies that a zero write pointer Gray code synchronizes and decodes
    // correctly to binary zero in the read clock domain.
    task automatic test_write_gray_zero();
        $display("Running test_write_gray_zero...");

        reset_all();
        wait_write_sync();

        // After reset, write pointer is 0. Synchronized value in read domain
        // should decode to 0, meaning FIFO appears empty.
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO should be empty after reset");
        end

        // Write one word to advance write pointer to 1.
        do_write();
        wait_write_sync();

        // Synchronized write pointer should now decode to 1 in read domain.
        // Read pointer is still 0, so FIFO should not be empty.
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO should not be empty after write");
        end

        // Read to return both pointers to 0.
        do_read();
        wait_write_sync();

        // Both pointers at 0, FIFO empty.
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO should be empty after read");
        end

        $display("PASS: write_gray_zero");
    endtask

    // Test: write_gray_nonzero
    // Verifies that non-zero write pointer Gray codes synchronize and decode
    // correctly to the expected binary values in the read clock domain.
    task automatic test_write_gray_nonzero();
        integer i;
        $display("Running test_write_gray_nonzero...");

        reset_all();

        // Write RAM_DEPTH-1 words to advance write pointer through non-zero values.
        for (i = 0; i < RAM_DEPTH-1; i++) begin
            do_write();
            wait_write_sync();

            // After each write, the synchronized write pointer in read domain
            // should be greater than read pointer (0), so FIFO not empty.
            if (rempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: FIFO should not be empty after %0d writes", i+1);
            end
        end

        // Write the final word to fill the FIFO completely.
        do_write();
        wait_write_sync();

        // Write pointer wrapped to 0 (RAM_DEPTH ahead of read pointer).
        // FIFO should be full.
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: FIFO should be full after %0d writes", RAM_DEPTH);
        end

        // Read all words to drain the FIFO.
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_read();
        end
        wait_write_sync();

        // Both pointers should be equal, FIFO empty.
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: FIFO should be empty after reading all");
        end

        $display("PASS: write_gray_nonzero");
    endtask

    // Test: read_gray_zero
    // Verifies that a zero read pointer Gray code synchronizes and decodes
    // correctly to binary zero in the write clock domain.
    task automatic test_read_gray_zero();
        $display("Running test_read_gray_zero...");

        reset_all();
        wait_read_sync();

        // After reset, read pointer is 0. Synchronized value in write domain
        // should decode to 0, meaning FIFO appears empty (not full).
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero: FIFO should not be full after reset");
        end

        // Write one word, then read it to advance read pointer to 1.
        do_write();
        wait_read_sync();
        do_read();
        wait_read_sync();

        // Synchronized read pointer should now decode to 1 in write domain.
        // Write pointer is at 1, so they are equal and FIFO not full.
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero: FIFO should not be full after read advances");
        end

        $display("PASS: read_gray_zero");
    endtask

    // Test: read_gray_nonzero
    // Verifies that non-zero read pointer Gray codes synchronize and decode
    // correctly to the expected binary values in the write clock domain.
    task automatic test_read_gray_nonzero();
        integer i;
        $display("Running test_read_gray_nonzero...");

        reset_all();

        // Fill the FIFO completely.
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
        end
        wait_read_sync();
        wait_write_sync();

        // FIFO should be full.
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: FIFO should be full after filling");
        end

        // Read words one by one, advancing read pointer through non-zero values.
        // After each read, the synchronized read pointer in write domain should
        // advance, causing wfull to deassert.
        for (i = 0; i < RAM_DEPTH-1; i++) begin
            do_read();
            wait_read_sync();

            // After reading, FIFO should not be full (read pointer advanced,
            // write pointer unchanged).
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: FIFO should not be full after %0d reads", i+1);
            end
        end

        // Read the last word.
        do_read();
        wait_read_sync();

        // Both pointers equal, FIFO empty.
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: FIFO should be empty after reading all");
        end

        $display("PASS: read_gray_nonzero");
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
        $finish;
    end

endmodule

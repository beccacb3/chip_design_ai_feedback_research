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
    // We need to allow enough time for the 2-stage synchronizer
    task automatic wait_write_sync();
        repeat(4) @(posedge rclk);
    endtask

    // Task: wait for read pointer to synchronize to write domain
    task automatic wait_read_sync();
        repeat(4) @(posedge wclk);
    endtask

    // Test: write_gray_zero
    task automatic test_write_gray_zero();
        logic [AWIDTH:0] expected_wr_ptr;
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_rck_wr_ptr;

        $display("Running test_write_gray_zero...");

        // Reset and verify initial state
        reset_all();

        // After reset, write pointer should be 0
        expected_wr_ptr = '0;
        expected_wr_gray = bin2gray(expected_wr_ptr);
        expected_rck_wr_ptr = gray2bin(expected_wr_gray);

        // Wait for synchronization
        wait_write_sync();

        // The synchronized write pointer in read domain should be 0
        // We can verify indirectly by checking that FIFO is empty
        // and that after a write, the read domain sees the data
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO should be empty after reset");
        end

        // Write one word to advance write pointer
        do_write();
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_wr_gray = bin2gray(expected_wr_ptr);
        expected_rck_wr_ptr = gray2bin(expected_wr_gray);

        // Wait for synchronization
        wait_write_sync();

        // Now FIFO should not be empty (write pointer advanced, read pointer still 0)
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO should not be empty after write");
        end

        // Read to return to zero state
        do_read();
        wait_write_sync();

        // Back to empty
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero: FIFO should be empty after read");
        end

        $display("PASS: write_gray_zero");
    endtask

    // Test: write_gray_nonzero
    task automatic test_write_gray_nonzero();
        logic [AWIDTH:0] expected_wr_ptr;
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_rck_wr_ptr;
        integer i;

        $display("Running test_write_gray_nonzero...");

        reset_all();

        // Write multiple words to advance write pointer to various non-zero values
        for (i = 0; i < RAM_DEPTH-1; i++) begin
            do_write();
            expected_wr_ptr = i + 1;
            expected_wr_gray = bin2gray(expected_wr_ptr);
            expected_rck_wr_ptr = gray2bin(expected_wr_gray);

            // Wait for synchronization
            wait_write_sync();

            // Verify that the synchronized value is correct by checking
            // that the FIFO is not empty (write ptr > read ptr)
            if (rempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: FIFO should not be empty after %0d writes", i+1);
            end

            // Verify that the write pointer in read domain matches expected
            // We can check this indirectly: after reading all but one, we should see almost_empty
            // But more directly, we can check that the level is correct
        end

        // Now fill the FIFO completely
        do_write(); // This should make it full (RAM_DEPTH writes total)
        wait_write_sync();

        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: FIFO should be full");
        end

        // Read all words to verify the write pointer was correctly synchronized
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_read();
        end
        wait_write_sync();

        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero: FIFO should be empty after reading all");
        end

        $display("PASS: write_gray_nonzero");
    endtask

    // Test: read_gray_zero
    task automatic test_read_gray_zero();
        logic [AWIDTH:0] expected_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        logic [AWIDTH:0] expected_wck_rd_ptr;

        $display("Running test_read_gray_zero...");

        reset_all();

        // After reset, read pointer should be 0
        expected_rd_ptr = '0;
        expected_rd_gray = bin2gray(expected_rd_ptr);
        expected_wck_rd_ptr = gray2bin(expected_rd_gray);

        // Wait for synchronization
        wait_read_sync();

        // The synchronized read pointer in write domain should be 0
        // Verify indirectly: FIFO should be empty, so wfull should be 0
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero: FIFO should not be full after reset");
        end

        // Write one word, then read it to advance read pointer
        do_write();
        wait_read_sync();
        do_read();
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_rd_gray = bin2gray(expected_rd_ptr);
        expected_wck_rd_ptr = gray2bin(expected_rd_gray);

        wait_read_sync();

        // After read, the synchronized read pointer should be 1
        // Write domain should see that FIFO is not full
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero: FIFO should not be full after read advances");
        end

        $display("PASS: read_gray_zero");
    endtask

    // Test: read_gray_nonzero
    task automatic test_read_gray_nonzero();
        logic [AWIDTH:0] expected_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        logic [AWIDTH:0] expected_wck_rd_ptr;
        integer i;

        $display("Running test_read_gray_nonzero...");

        reset_all();

        // Write several words
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
        end
        wait_read_sync();
        wait_write_sync();

        // FIFO should be full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: FIFO should be full");
        end

        // Read words one by one, advancing read pointer to various non-zero values
        for (i = 0; i < RAM_DEPTH-1; i++) begin
            do_read();
            expected_rd_ptr = i + 1;
            expected_rd_gray = bin2gray(expected_rd_ptr);
            expected_wck_rd_ptr = gray2bin(expected_rd_gray);

            // Wait for synchronization
            wait_read_sync();

            // After reading, FIFO should not be full anymore
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: FIFO should not be full after %0d reads", i+1);
            end

            // Verify almost_full behavior
            // After reading 1 word from full, we should be at RAM_DEPTH-1 words
            // almost_full threshold is RAM_DEPTH-2, so we should see almost_full deasserted
            if (i == 0) begin
                // After first read, level = RAM_DEPTH-1, which is > ALMOST_FULL_THRESH (RAM_DEPTH-2)
                // So walmost_full should still be asserted
                if (walmost_full !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: walmost_full should be asserted after 1 read from full");
                end
            end
            if (i == 1) begin
                // After second read, level = RAM_DEPTH-2, which equals ALMOST_FULL_THRESH
                // walmost_full should be deasserted
                if (walmost_full !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero: walmost_full should be deasserted after 2 reads from full");
                end
            end
        end

        // Read the last word
        do_read();
        expected_rd_ptr = RAM_DEPTH;
        expected_rd_gray = bin2gray(expected_rd_ptr);
        expected_wck_rd_ptr = gray2bin(expected_rd_gray);

        wait_read_sync();

        // FIFO should be empty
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

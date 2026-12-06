module tb_REQ_GRAY_ENCODING;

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
    task automatic reset_all();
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

    // Task to wait for synchronization
    task automatic wait_sync();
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
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch. Expected: %b, Actual: %b",
                   expected_gray, actual_gray);
        end
    endtask

    // Check read pointer Gray encoding
    task automatic check_read_gray(input logic [AWIDTH:0] expected_bin);
        logic [AWIDTH:0] expected_gray;
        logic [AWIDTH:0] actual_gray;
        expected_gray = binary_to_gray(expected_bin);
        actual_gray = dut.rd_gray;
        if (actual_gray !== expected_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch. Expected: %b, Actual: %b",
                   expected_gray, actual_gray);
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

        // Test 7: Verify Gray code property (only one bit changes)
        $display("Test 7: Verify Gray code single-bit change property");
        reset_all();
        logic [AWIDTH:0] prev_gray;
        logic [AWIDTH:0] curr_gray;
        logic [AWIDTH:0] diff;

        // Check write pointer Gray transitions
        prev_gray = binary_to_gray(0);
        for (int i = 1; i <= 8; i++) begin
            do_write();
            wait_sync();
            curr_gray = dut.wr_gray;
            diff = prev_gray ^ curr_gray;
            // Count number of 1s in diff
            if ($countones(diff) != 1) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write Gray code transition from %b to %b changed %0d bits, expected 1",
                       prev_gray, curr_gray, $countones(diff));
            end
            prev_gray = curr_gray;
        end
        $display("  Write pointer Gray transitions: PASSED");

        // Check read pointer Gray transitions
        reset_all();
        for (int i = 0; i < 8; i++) begin
            do_write();
        end
        wait_sync();

        prev_gray = binary_to_gray(0);
        for (int i = 1; i <= 8; i++) begin
            do_read();
            wait_sync();
            curr_gray = dut.rd_gray;
            diff = prev_gray ^ curr_gray;
            if ($countones(diff) != 1) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read Gray code transition from %b to %b changed %0d bits, expected 1",
                       prev_gray, curr_gray, $countones(diff));
            end
            prev_gray = curr_gray;
        end
        $display("  Read pointer Gray transitions: PASSED");

        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    end

endmodule

module tb_REQ_WRITE_OPERATION;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Expected state tracking
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;

    // Test control
    integer test_num;
    integer i;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize expected state after reset
    task automatic init_expected_state();
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = {DW{1'b0}};
        end
    endtask

    // Task to apply reset and wait for DUT to settle
    task automatic apply_reset();
        // Drive reset active (active-low) on negedge to avoid races
        @(negedge clk);
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = {DW{1'b0}};
        // Hold reset for at least one full clock cycle
        @(posedge clk);
        // Deassert reset on negedge to ensure clean transition
        @(negedge clk);
        rst = 1'b1;
        // Wait for DUT to sample deasserted reset and outputs to stabilize
        @(posedge clk);
        @(posedge clk);
        // Allow combinational outputs to settle
        #2;
        init_expected_state();
        // Verify DUT outputs are valid after reset
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After reset: full flag mismatch. Expected 0, got %b", full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After reset: empty flag mismatch. Expected 1, got %b", empty);
        end
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
        @(posedge clk);
        #2;
        init_expected_state();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After clear: full flag mismatch. Expected 0, got %b", full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After clear: empty flag mismatch. Expected 1, got %b", empty);
        end
    endtask

    // Task to perform a write operation and check results
    task automatic write_check(input [DW:1] data, input bit expect_success);
        // Drive stimulus on negedge to avoid races
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        clr = 1'b0;
        rst = 1'b1;

        // Update expected state if write should succeed
        if (expect_success) begin
            expected_mem[expected_wp] = data;
            expected_wp = expected_wp + 2'b01;
            // Check if FIFO becomes full
            if ((expected_wp == expected_rp) && !expected_gb) begin
                expected_gb   = 1'b1;
                expected_full = 1'b1;
                expected_empty = 1'b0;
            end else begin
                expected_empty = 1'b0;
            end
        end

        // Sample after rising edge with settling delay
        @(posedge clk);
        #2;

        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: full flag mismatch. Expected %b, got %b",
                   test_num, expected_full, full);
        end

        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: empty flag mismatch. Expected %b, got %b",
                   test_num, expected_empty, empty);
        end

        // Deassert we on negedge
        @(negedge clk);
        we = 1'b0;
        @(posedge clk);
    endtask

    // Task to read and verify data
    task automatic read_check(input [DW:1] expected_data, input bit expect_success);
        @(negedge clk);
        re  = 1'b1;
        we  = 1'b0;
        clr = 1'b0;
        rst = 1'b1;

        if (expect_success) begin
            expected_rp = expected_rp + 2'b01;
            if ((expected_wp == expected_rp) && expected_gb) begin
                expected_gb   = 1'b0;
                expected_full = 1'b0;
                expected_empty = 1'b1;
            end else begin
                expected_full = 1'b0;
                expected_empty = 1'b0;
            end
        end

        @(posedge clk);
        #2;

        if (expect_success) begin
            if (dout !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: read data mismatch. Expected %h, got %h",
                       test_num, expected_data, dout);
            end
        end

        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: full flag mismatch after read. Expected %b, got %b",
                   test_num, expected_full, full);
        end

        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: empty flag mismatch after read. Expected %b, got %b",
                   test_num, expected_empty, empty);
        end

        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        test_num = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: write_when_empty (write to first slot)
        // ============================================
        test_num = 1;
        $display("Test %0d: write_when_empty (write to first slot)", test_num);
        write_check(8'hA5, 1'b1); // Write A5 to slot 0
        // Verify by reading back
        read_check(8'hA5, 1'b1);

        // ============================================
        // Test 2: write_to_first_slot after reset
        // ============================================
        test_num = 2;
        $display("Test %0d: write_to_first_slot after reset", test_num);
        apply_reset();
        write_check(8'h5A, 1'b1); // Write 5A to slot 0
        read_check(8'h5A, 1'b1);

        // ============================================
        // Test 3: write_when_not_full (multiple writes)
        // ============================================
        test_num = 3;
        $display("Test %0d: write_when_not_full (fill FIFO)", test_num);
        apply_reset();
        write_check(8'h11, 1'b1); // slot 0
        write_check(8'h22, 1'b1); // slot 1
        write_check(8'h33, 1'b1); // slot 2
        write_check(8'h44, 1'b1); // slot 3 (should become full)
        // Verify full flag
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be full after 4 writes", test_num);
        end
        // Read back all data in order
        read_check(8'h11, 1'b1);
        read_check(8'h22, 1'b1);
        read_check(8'h33, 1'b1);
        read_check(8'h44, 1'b1);

        // ============================================
        // Test 4: write_to_last_slot (wrap-around)
        // ============================================
        test_num = 4;
        $display("Test %0d: write_to_last_slot (wrap-around)", test_num);
        apply_reset();
        // Write 3 items, read 2, then write 2 more to test wrap
        write_check(8'hAA, 1'b1); // slot 0
        write_check(8'hBB, 1'b1); // slot 1
        write_check(8'hCC, 1'b1); // slot 2
        read_check(8'hAA, 1'b1);  // read slot 0
        read_check(8'hBB, 1'b1);  // read slot 1
        // Now wp=3, rp=2
        write_check(8'hDD, 1'b1); // slot 3 (last slot)
        write_check(8'hEE, 1'b1); // slot 0 (wrap to first slot)
        // Verify by reading
        read_check(8'hCC, 1'b1);  // slot 2
        read_check(8'hDD, 1'b1);  // slot 3
        read_check(8'hEE, 1'b1);  // slot 0

        // ============================================
        // Test 5: write when full (should be ignored)
        // ============================================
        test_num = 5;
        $display("Test %0d: write when full (should be ignored)", test_num);
        apply_reset();
        write_check(8'h11, 1'b1); // slot 0
        write_check(8'h22, 1'b1); // slot 1
        write_check(8'h33, 1'b1); // slot 2
        write_check(8'h44, 1'b1); // slot 3, full
        // Attempt write when full
        write_check(8'hFF, 1'b0); // should be ignored
        // Read back to verify data integrity
        read_check(8'h11, 1'b1);
        read_check(8'h22, 1'b1);
        read_check(8'h33, 1'b1);
        read_check(8'h44, 1'b1);
        // FIFO should be empty now
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be empty after reading all", test_num);
        end

        // ============================================
        // Test 6: clear operation and write after clear
        // ============================================
        test_num = 6;
        $display("Test %0d: clear operation and write after clear", test_num);
        apply_reset();
        write_check(8'h11, 1'b1);
        write_check(8'h22, 1'b1);
        apply_clear();
        // After clear, should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be empty after clear", test_num);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should not be full after clear", test_num);
        end
        // Write after clear
        write_check(8'h99, 1'b1);
        read_check(8'h99, 1'b1);

        // ============================================
        // Test 7: write pointer wrap-around verification
        // ============================================
        test_num = 7;
        $display("Test %0d: write pointer wrap-around verification", test_num);
        apply_reset();
        // Fill FIFO
        write_check(8'h01, 1'b1);
        write_check(8'h02, 1'b1);
        write_check(8'h03, 1'b1);
        write_check(8'h04, 1'b1);
        // Read one
        read_check(8'h01, 1'b1);
        // Write one (should go to slot 0, wrapping)
        write_check(8'h05, 1'b1);
        // Read remaining
        read_check(8'h02, 1'b1);
        read_check(8'h03, 1'b1);
        read_check(8'h04, 1'b1);
        read_check(8'h05, 1'b1);

        // ============================================
        // Test 8: write with we=0 (should not write)
        // ============================================
        test_num = 8;
        $display("Test %0d: write with we=0 (should not write)", test_num);
        apply_reset();
        // Drive data but keep we=0
        @(negedge clk);
        din = 8'hFF;
        we  = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        #2;
        // FIFO should still be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be empty when we=0", test_num);
        end
        // Now do a real write and read back
        write_check(8'hAB, 1'b1);
        read_check(8'hAB, 1'b1);

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule

module tb_REQ_CLEAR_OPERATION;

    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT interface signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Expected state tracking
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;
    logic expected_full;
    logic expected_empty;

    // Task to initialize expected state to default (empty FIFO)
    task automatic init_expected_state();
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        // Memory contents are not checked after clear/reset, only pointers and flags
    endtask

    // Task to apply reset sequence
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        init_expected_state();
    endtask

    // Task to wait for a specified number of clock cycles (posedge to posedge)
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to perform a write operation and update expected state
    task automatic do_write(input logic [DW:1] data);
        // Pre-condition: FIFO should not be full
        if (expected_full) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted write while FIFO expected full");
        end
        @(negedge clk);
        we = 1'b1;
        re = 1'b0;
        din = data;
        clr = 1'b0;
        @(posedge clk);
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Check if full condition occurs
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
            expected_full = 1'b1;
        end
        expected_empty = 1'b0;
        // Deassert we after posedge
        @(negedge clk);
        we = 1'b0;
    endtask

    // Task to perform a read operation and update expected state
    task automatic do_read();
        // Pre-condition: FIFO should not be empty
        if (expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted read while FIFO expected empty");
        end
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        if (expected_gb) begin
            expected_gb = 1'b0;
            expected_full = 1'b0;
        end
        if (expected_wp == expected_rp) begin
            expected_empty = 1'b1;
        end
        // Deassert re after posedge
        @(negedge clk);
        re = 1'b0;
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_state(string scenario);
        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full flag mismatch. Expected %b, got %b",
                   scenario, expected_full, full);
        end
        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty flag mismatch. Expected %b, got %b",
                   scenario, expected_empty, empty);
        end
        // If not empty, check dout matches expected data at read pointer
        if (!expected_empty) begin
            if (dout !== expected_mem[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: dout mismatch. Expected %h, got %h",
                       scenario, expected_mem[expected_rp], dout);
            end
        end
    endtask

    // Task to assert clear and verify FIFO returns to default state
    task automatic assert_clear_and_check(string scenario);
        @(negedge clk);
        clr = 1'b1;
        we = 1'b0;
        re = 1'b0;
        @(posedge clk);
        // After clear, FIFO should be empty with pointers and gb reset
        init_expected_state();
        // Check outputs immediately after posedge where clr was sampled
        check_state(scenario);
        // Deassert clr
        @(negedge clk);
        clr = 1'b0;
        // Check again after clr deassertion to ensure state persists
        @(posedge clk);
        check_state({scenario, " after clr deassert"});
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        // Initialize clock and signals
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};

        // Apply reset to start from known state
        apply_reset();
        wait_cycles(2);

        // ---------------------------------------------------------------
        // Scenario 1: clear_asserted
        // Description: Assert clear when FIFO is empty and verify default state.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted");
        // FIFO is already empty after reset
        assert_clear_and_check("clear_asserted");

        // ---------------------------------------------------------------
        // Scenario 2: clear_asserted_with_we
        // Description: Assert clear while write enable is active.
        // First, write some data to make FIFO non-empty, then assert clr
        // simultaneously with we, and verify FIFO clears.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_we");

        // Write two data items to get FIFO into a non-empty state
        do_write(8'hA5);
        do_write(8'h5A);
        check_state("clear_asserted_with_we: after writes");

        // Now assert clr while we is also asserted
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b1;  // we active simultaneously
        re  = 1'b0;
        din = 8'hFF; // irrelevant data
        @(posedge clk);
        // FIFO should be cleared regardless of we
        init_expected_state();
        check_state("clear_asserted_with_we: during clr+we");
        @(negedge clk);
        clr = 1'b0;
        we  = 1'b0;
        @(posedge clk);
        check_state("clear_asserted_with_we: after clr+we deassert");

        // ---------------------------------------------------------------
        // Scenario 3: clear_asserted_with_re
        // Description: Assert clear while read enable is active.
        // First, write data, then read one item to make FIFO non-empty but not full,
        // then assert clr simultaneously with re, and verify FIFO clears.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_re");

        // Write three data items
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        // Read one item to leave FIFO with two items
        do_read();
        check_state("clear_asserted_with_re: after writes and read");

        // Now assert clr while re is also asserted
        @(negedge clk);
        clr = 1'b1;
        re  = 1'b1;  // re active simultaneously
        we  = 1'b0;
        @(posedge clk);
        // FIFO should be cleared regardless of re
        init_expected_state();
        check_state("clear_asserted_with_re: during clr+re");
        @(negedge clk);
        clr = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        check_state("clear_asserted_with_re: after clr+re deassert");

        // ---------------------------------------------------------------
        // Additional corner case: clear when FIFO is full
        // ---------------------------------------------------------------
        $display("Running scenario: clear_when_full");

        // Fill FIFO completely
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        check_state("clear_when_full: FIFO full");
        if (!expected_full) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO not full before clear test");
        end

        // Assert clear
        assert_clear_and_check("clear_when_full");

        // ---------------------------------------------------------------
        // Additional corner case: clear when FIFO is empty (already covered,
        // but verify that subsequent operations work correctly after clear)
        // ---------------------------------------------------------------
        $display("Running scenario: post_clear_operation");

        // After clear, FIFO should be empty and ready for new writes
        do_write(8'h42);
        check_state("post_clear_operation: write after clear");
        do_read();
        check_state("post_clear_operation: read after clear");
        if (!expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO not empty after read following clear");
        end

        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        $finish;
    end

endmodule

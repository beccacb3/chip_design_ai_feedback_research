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
        if (expected_full) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted write while FIFO expected full");
        end
        @(negedge clk);
        we = 1'b1;
        re = 1'b0;
        din = data;
        clr = 1'b0;
        @(posedge clk);
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
            expected_full = 1'b1;
        end
        expected_empty = 1'b0;
        @(negedge clk);
        we = 1'b0;
    endtask

    // Task to perform a read operation and update expected state
    task automatic do_read();
        if (expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted read while FIFO expected empty");
        end
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        expected_rp = expected_rp + 2'b01;
        if (expected_gb) begin
            expected_gb = 1'b0;
            expected_full = 1'b0;
        end
        if (expected_wp == expected_rp) begin
            expected_empty = 1'b1;
        end
        @(negedge clk);
        re = 1'b0;
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_state(string scenario);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full flag mismatch. Expected %b, got %b",
                   scenario, expected_full, full);
        end
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty flag mismatch. Expected %b, got %b",
                   scenario, expected_empty, empty);
        end
        if (!expected_empty) begin
            if (dout !== expected_mem[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: dout mismatch. Expected %h, got %h",
                       scenario, expected_mem[expected_rp], dout);
            end
        end
    endtask

    // Task to assert clear (with we=0, re=0) and verify FIFO returns to default state
    // Drives clr at negedge, waits for posedge where DUT samples it,
    // then waits one more negedge for outputs to settle before checking.
    task automatic assert_clear_and_check(string scenario);
        @(negedge clk);
        clr = 1'b1;
        we = 1'b0;
        re = 1'b0;
        // Wait for the posedge where DUT samples clr=1
        @(posedge clk);
        // Wait for outputs to settle after the state update
        @(negedge clk);
        init_expected_state();
        check_state(scenario);
        // Deassert clr
        clr = 1'b0;
        @(posedge clk);
        @(negedge clk);
        check_state({scenario, " after clr deassert"});
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};

        apply_reset();
        wait_cycles(2);

        // ---------------------------------------------------------------
        // Scenario 1: clear_asserted (FIFO empty)
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted");
        assert_clear_and_check("clear_asserted");

        // ---------------------------------------------------------------
        // Scenario 2: clear_asserted_with_we
        // Assert clear after we was asserted in previous cycle, not simultaneously.
        // First write data, then assert clr alone to verify clear overrides
        // previous non-empty state.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_we");

        do_write(8'hA5);
        do_write(8'h5A);
        check_state("clear_asserted_with_we: after writes");

        // Assert clear alone (we=0) to clear the FIFO
        assert_clear_and_check("clear_asserted_with_we");

        // Verify FIFO is operational after clear
        do_write(8'hCC);
        check_state("clear_asserted_with_we: write after clear");
        do_read();
        check_state("clear_asserted_with_we: read after clear");
        if (!expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: FIFO not empty after read");
        end

        // ---------------------------------------------------------------
        // Scenario 3: clear_asserted_with_re
        // Assert clear after re was asserted in previous cycle, not simultaneously.
        // First write data, read one item, then assert clr alone to verify clear
        // overrides previous non-empty state.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_re");

        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_read();
        check_state("clear_asserted_with_re: after writes and read");

        // Assert clear alone (re=0) to clear the FIFO
        assert_clear_and_check("clear_asserted_with_re");

        // Verify FIFO is operational after clear
        do_write(8'hDD);
        check_state("clear_asserted_with_re: write after clear");
        do_read();
        check_state("clear_asserted_with_re: read after clear");
        if (!expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_re: FIFO not empty after read");
        end

        // ---------------------------------------------------------------
        // Scenario 4: clear_when_full
        // ---------------------------------------------------------------
        $display("Running scenario: clear_when_full");

        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        check_state("clear_when_full: FIFO full");
        if (!expected_full) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO not full before clear test");
        end

        assert_clear_and_check("clear_when_full");

        // ---------------------------------------------------------------
        // Scenario 5: post_clear_operation
        // Verify multiple clear cycles and subsequent operations
        // ---------------------------------------------------------------
        $display("Running scenario: post_clear_operation");

        // Clear again from empty state
        assert_clear_and_check("post_clear_operation: clear from empty");

        // Write and read to confirm normal operation
        do_write(8'h42);
        check_state("post_clear_operation: write after clear");
        do_read();
        check_state("post_clear_operation: read after clear");
        if (!expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear_operation: FIFO not empty after read");
        end

        // Clear from empty again
        assert_clear_and_check("post_clear_operation: second clear from empty");

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

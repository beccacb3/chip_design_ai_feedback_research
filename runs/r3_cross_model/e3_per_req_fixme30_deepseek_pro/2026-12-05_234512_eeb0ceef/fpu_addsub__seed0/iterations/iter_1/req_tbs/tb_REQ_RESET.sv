module tb_REQ_RESET;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task to check that outputs are in reset state (all zeros)
    task automatic check_reset_state;
        // After reset, all outputs and internal state should be zero/default.
        // We can only observe out and ready directly.
        // The specification says: "When the reset signal is asserted, the module
        // must initialize all internal pipeline registers, control signals, and
        // the output to their default zero states."
        // Therefore, out should be 64'd0 and ready should be 1'b0.
        if (out !== 64'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, out is %h, expected 64'd0", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, ready is %b, expected 1'b0", ready);
        end
    endtask

    // Task to drive a complete operation and wait for ready
    // This is used to verify that after reset, the pipeline is clean and
    // a fresh operation can be started correctly.
    task automatic run_operation_and_check(
        input logic        op,
        input logic [1:0]  rm,
        input logic [63:0] a,
        input logic [63:0] b
    );
        integer timeout;
        // Apply inputs on negedge to avoid races with posedge sampling
        @(negedge clk);
        enable = 1'b1;
        fpu_op = op;
        rmode  = rm;
        opa    = a;
        opb    = b;

        // Wait one cycle, then deassert enable
        @(negedge clk);
        enable = 1'b0;

        // Wait for ready (with timeout) - avoid 'break' by using a for loop with early exit condition
        timeout = 0;
        while (timeout < 50) begin
            @(negedge clk);
            if (ready) begin
                timeout = 50; // force exit
            end else begin
                timeout = timeout + 1;
            end
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_RESET] Operation did not complete (ready not asserted) within timeout");
        end
    endtask

    // ------------------------------------------------------------
    // Test scenarios
    // ------------------------------------------------------------
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'd0;
        opb    = 64'd0;

        // Apply reset initially and hold for several cycles
        rst = 1'b1;
        repeat (5) @(negedge clk);

        // --------------------------------------------------------
        // Scenario 1: reset_asserted
        // Check state immediately after reset while rst is still high
        // --------------------------------------------------------
        $display("Checking reset_asserted...");
        check_reset_state();

        // Release reset and wait for outputs to settle
        @(negedge clk);
        rst = 1'b0;
        // Wait a full clock cycle to allow DUT to update after reset release
        @(posedge clk);
        @(negedge clk);
        check_reset_state();

        // --------------------------------------------------------
        // Scenario 2: reset_without_enable
        // Apply reset when enable is low, then check state
        // --------------------------------------------------------
        $display("Checking reset_without_enable...");

        // First, run a normal operation to put some non-zero state into pipeline
        run_operation_and_check(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0

        // Now assert reset while enable is low
        @(negedge clk);
        enable = 1'b0;
        rst    = 1'b1;
        repeat (3) @(negedge clk);

        // Check state while reset is asserted
        check_reset_state();

        // Release reset and wait for outputs to settle
        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);
        @(negedge clk);
        check_reset_state();

        // --------------------------------------------------------
        // Scenario 3: reset_with_enable
        // Apply reset when enable is high, then check state
        // --------------------------------------------------------
        $display("Checking reset_with_enable...");

        // Run another operation to get non-zero state
        run_operation_and_check(1'b1, 2'b01, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0

        // Now assert reset while enable is high
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b0;
        rmode  = 2'b10;
        opa    = 64'h3FF0000000000000;
        opb    = 64'h3FF0000000000000;
        rst    = 1'b1;
        repeat (3) @(negedge clk);

        // Check state while reset is asserted (enable is also high)
        check_reset_state();

        // Release reset and wait for outputs to settle
        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);
        @(negedge clk);
        check_reset_state();

        // After reset with enable high, the module should not start processing
        // the previously applied inputs because reset clears everything.
        // Verify that ready stays low until a new enable pulse is given.
        repeat (5) @(negedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset with enable, ready asserted unexpectedly");
        end

        // Now start a fresh operation to ensure pipeline works correctly after reset
        run_operation_and_check(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000);

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule

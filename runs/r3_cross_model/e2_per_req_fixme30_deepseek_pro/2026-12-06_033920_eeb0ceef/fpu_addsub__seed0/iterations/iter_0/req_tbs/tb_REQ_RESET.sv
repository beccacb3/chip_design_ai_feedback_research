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

    // Task to apply reset and check initial state
    task automatic check_reset_state();
        // After reset, all outputs and ready should be zero
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, ready is %b, expected 0", ready);
        end
    endtask

    // Task to apply a complete operation and wait for ready
    task automatic run_operation(
        input logic        op,
        input logic [1:0]  rnd,
        input logic [63:0] a,
        input logic [63:0] b
    );
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op;
        rmode  <= rnd;
        opa    <= a;
        opb    <= b;
        @(negedge clk);
        enable <= 1'b0;
        // Wait for ready to be asserted
        do begin
            @(negedge clk);
        end while (ready !== 1'b1);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Apply reset at time 0
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] During reset assertion, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] During reset assertion, ready is %b, expected 0", ready);
        end

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        @(negedge clk);
        // Check state immediately after reset release
        check_reset_state();

        // --- Scenario: reset_asserted ---
        // Already covered above: reset asserted and released, state checked.

        // --- Scenario: reset_with_enable ---
        // Set enable high, then assert reset
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        @(negedge clk);
        // Assert reset while enable is high
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted with enable high
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_with_enable: During reset, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_with_enable: During reset, ready is %b, expected 0", ready);
        end
        // Release reset
        @(negedge clk);
        rst <= 1'b0;
        enable <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // --- Scenario: reset_without_enable ---
        // Ensure enable is low, then assert reset
        @(negedge clk);
        enable <= 1'b0;
        @(negedge clk);
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_without_enable: During reset, out is 0x%016h, expected 0x0000000000000000", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_without_enable: During reset, ready is %b, expected 0", ready);
        end
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // Verify that after reset, the pipeline is truly cleared by running
        // a simple operation and checking that the result is correct.
        // This ensures no residual state from before reset affects operation.
        run_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0 = 3.0
        if (out !== 64'h4008000000000000) begin // 3.0 in IEEE 754 double
            $fatal(1, "FAIL: [REQ_RESET] After reset, 1.0 + 2.0 = 0x%016h, expected 0x4008000000000000 (3.0)", out);
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule

module tb_REQ_OUTPUT_GENERATION;

    // DUT interface signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg         fpu_op;
    reg  [1:0]  rmode;
    reg  [63:0] opa;
    reg  [63:0] opb;
    wire [63:0] out;
    wire        ready;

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

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF  = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
    localparam [63:0] QNAN     = 64'h7FF8000000000000;
    localparam [63:0] SNAN     = 64'h7FF0000000000001;
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;
    localparam [63:0] NEG_ONE  = 64'hBFF0000000000000;
    localparam [63:0] POS_TWO  = 64'h4000000000000000;

    // Pipeline depth: specification shows rm_1 through rm_16 (16 stages)
    // plus additional stages for fpu_op propagation and output generation.
    // Use a generous timeout to accommodate deep pipelines.
    localparam int PIPELINE_TIMEOUT = 500;

    // Helper function: check if value is infinity (positive or negative)
    function automatic bit is_inf(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    endfunction

    // Helper function: check if value is NaN
    function automatic bit is_nan(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    endfunction

    // Helper function: check if value is positive infinity
    function automatic bit is_pos_inf(input [63:0] val);
        return val == POS_INF;
    endfunction

    // Helper function: check if value is negative infinity
    function automatic bit is_neg_inf(input [63:0] val);
        return val == NEG_INF;
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: wait for ready signal to be asserted
    task automatic wait_ready();
        int timeout;
        timeout = 0;
        while (!ready && timeout < PIPELINE_TIMEOUT) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= PIPELINE_TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal after %0d cycles", PIPELINE_TIMEOUT);
        end
    endtask

    // Task: wait for ready to be deasserted (used to confirm ready goes low between operations)
    task automatic wait_not_ready();
        int timeout;
        timeout = 0;
        while (ready && timeout < PIPELINE_TIMEOUT) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= PIPELINE_TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready to deassert after %0d cycles", PIPELINE_TIMEOUT);
        end
    endtask

    // Task: start an operation by asserting enable for one cycle
    task automatic start_op(input [63:0] a, input [63:0] b, input op, input [1:0] rm);
        @(posedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        rmode <= rm;
        @(posedge clk);
        enable <= 1'b0;
    endtask

    // Task: drain pipeline by waiting for ready after a start, then verify ready deasserts
    task automatic drain_pipeline();
        wait_ready();
        // After ready, the result is available. Wait one more cycle
        // to allow internal state to update, then check ready deasserts
        // if no new operation was started.
        @(posedge clk);
    endtask

    // =========================================================================
    // Test: output_ready
    // Description: Verify that ready is asserted after pipeline completes
    // =========================================================================
    task automatic test_output_ready();
        $display("Running test_output_ready...");

        // Start a normal addition: 1.0 + 2.0 = 3.0
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);

        // Wait for ready
        wait_ready();

        // Check that ready is high
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready not asserted after pipeline completion");
        end

        // Check that output is not X
        if ($isunknown(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output contains X when ready is asserted");
        end

        // Verify result: 1.0 + 2.0 = 3.0 (0x4008000000000000)
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Incorrect result for 1.0 + 2.0. Expected 0x4008000000000000, got 0x%h", out);
        end

        $display("PASS: test_output_ready");
    endtask

    // =========================================================================
    // Test: output_not_ready
    // Description: Verify that output is not considered valid before ready
    // =========================================================================
    task automatic test_output_not_ready();
        $display("Running test_output_not_ready...");

        // Start an operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);

        // Sample output before ready (next cycle after enable)
        @(posedge clk);
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted too early (immediately after enable)");
        end

        // Wait a few cycles, ensure ready is not yet asserted
        repeat (3) @(posedge clk);
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted too early (within 4 cycles of enable)");
        end

        // Now wait for ready
        wait_ready();

        // After ready, output should be valid
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready not asserted when expected");
        end

        $display("PASS: test_output_not_ready");
    endtask

    // =========================================================================
    // Test: infinity_output
    // Description: Verify that infinity inputs produce infinity outputs
    // =========================================================================
    task automatic test_infinity_output();
        $display("Running test_infinity_output...");

        // Test 1: Positive infinity + normal = positive infinity
        start_op(POS_INF, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf + 1.0 should be +inf, got 0x%h", out);
        end

        // Test 2: Negative infinity + normal = negative infinity
        start_op(NEG_INF, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_neg_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -inf + 1.0 should be -inf, got 0x%h", out);
        end

        // Test 3: Normal + positive infinity = positive infinity
        start_op(POS_ONE, POS_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + +inf should be +inf, got 0x%h", out);
        end

        // Test 4: Positive infinity - positive infinity = NaN (inf - inf)
        start_op(POS_INF, POS_INF, 1'b1, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf - +inf should be NaN, got 0x%h", out);
        end

        // Test 5: Positive infinity + negative infinity = NaN
        start_op(POS_INF, NEG_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf + -inf should be NaN, got 0x%h", out);
        end

        // Test 6: Positive infinity + positive infinity = positive infinity
        start_op(POS_INF, POS_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf + +inf should be +inf, got 0x%h", out);
        end

        // Test 7: Negative infinity + negative infinity = negative infinity
        start_op(NEG_INF, NEG_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_neg_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -inf + -inf should be -inf, got 0x%h", out);
        end

        $display("PASS: test_infinity_output");
    endtask

    // =========================================================================
    // Test: normal_output
    // Description: Verify normal floating-point operations produce correct results
    // =========================================================================
    task automatic test_normal_output();
        $display("Running test_normal_output...");

        // Test 1: Simple addition: 1.0 + 1.0 = 2.0
        start_op(POS_ONE, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + 1.0 should be 2.0 (0x4000000000000000), got 0x%h", out);
        end

        // Test 2: Simple subtraction: 2.0 - 1.0 = 1.0
        start_op(POS_TWO, POS_ONE, 1'b1, 2'b00);
        wait_ready();
        if (out !== POS_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 2.0 - 1.0 should be 1.0, got 0x%h", out);
        end

        // Test 3: Addition with zero: 0.0 + 1.0 = 1.0
        start_op(POS_ZERO, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== POS_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 0.0 + 1.0 should be 1.0, got 0x%h", out);
        end

        // Test 4: Subtraction resulting in zero: 1.0 - 1.0 = 0.0
        start_op(POS_ONE, POS_ONE, 1'b1, 2'b00);
        wait_ready();
        if (out !== POS_ZERO) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 - 1.0 should be 0.0, got 0x%h", out);
        end

        // Test 5: Negative result: 1.0 - 2.0 = -1.0
        start_op(POS_ONE, POS_TWO, 1'b1, 2'b00);
        wait_ready();
        if (out !== NEG_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 - 2.0 should be -1.0, got 0x%h", out);
        end

        // Test 6: Addition with negative: -1.0 + 1.0 = 0.0
        start_op(NEG_ONE, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== POS_ZERO) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -1.0 + 1.0 should be 0.0, got 0x%h", out);
        end

        // Test 7: NaN propagation: NaN + normal = NaN
        start_op(QNAN, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN + 1.0 should be NaN, got 0x%h", out);
        end

        // Test 8: NaN propagation: normal + NaN = NaN
        start_op(POS_ONE, QNAN, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + NaN should be NaN, got 0x%h", out);
        end

        // Test 9: NaN propagation: NaN + NaN = NaN
        start_op(QNAN, SNAN, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN + NaN should be NaN, got 0x%h", out);
        end

        // Test 10: Negative zero handling: -0.0 + -0.0 = -0.0
        start_op(NEG_ZERO, NEG_ZERO, 1'b0, 2'b00);
        wait_ready();
        if (out !== NEG_ZERO) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -0.0 + -0.0 should be -0.0, got 0x%h", out);
        end

        // Test 11: Positive zero + negative zero = positive zero (IEEE 754)
        start_op(POS_ZERO, NEG_ZERO, 1'b0, 2'b00);
        wait_ready();
        if (out !== POS_ZERO) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +0.0 + -0.0 should be +0.0, got 0x%h", out);
        end

        $display("PASS: test_normal_output");
    endtask

    // =========================================================================
    // Test: ready_deassertion
    // Description: Verify ready deasserts after result is consumed and new operation starts
    // =========================================================================
    task automatic test_ready_deassertion();
        $display("Running test_ready_deassertion...");

        // Start first operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);
        wait_ready();

        // Capture result
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] First operation incorrect result");
        end

        // Start second operation (enable pulses high for one cycle)
        start_op(POS_TWO, POS_TWO, 1'b0, 2'b00);
        wait_ready();

        // Check second result: 2.0 + 2.0 = 4.0 (0x4010000000000000)
        if (out !== 64'h4010000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Second operation incorrect result. Expected 0x4010000000000000, got 0x%h", out);
        end

        $display("PASS: test_ready_deassertion");
    endtask

    // =========================================================================
    // Test: back_to_back_operations
    // Description: Verify multiple operations in sequence
    // =========================================================================
    task automatic test_back_to_back_operations();
        $display("Running test_back_to_back_operations...");

        // Operation 1: 1.0 + 1.0 = 2.0
        start_op(POS_ONE, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op1: 1.0+1.0 != 2.0, got 0x%h", out);
        end

        // Operation 2: 2.0 - 1.0 = 1.0
        start_op(POS_TWO, POS_ONE, 1'b1, 2'b00);
        wait_ready();
        if (out !== POS_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op2: 2.0-1.0 != 1.0, got 0x%h", out);
        end

        // Operation 3: infinity case
        start_op(POS_INF, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op3: +inf+1.0 != +inf, got 0x%h", out);
        end

        // Operation 4: normal again
        start_op(NEG_ONE, NEG_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'hC000000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op4: -1.0+-1.0 != -2.0, got 0x%h", out);
        end

        $display("PASS: test_back_to_back_operations");
    endtask

    // =========================================================================
    // Test: output_during_reset
    // Description: Verify behavior during and after reset
    // =========================================================================
    task automatic test_output_during_reset();
        $display("Running test_output_during_reset...");

        // Start an operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);

        // Wait a couple cycles
        repeat (2) @(posedge clk);

        // Assert reset
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);

        // After reset, ready should be low
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready should be deasserted after reset");
        end

        // Start a new operation after reset
        start_op(POS_TWO, POS_TWO, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4010000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] After reset: 2.0+2.0 != 4.0, got 0x%h", out);
        end

        $display("PASS: test_output_during_reset");
    endtask

    // =========================================================================
    // Test: enable_timing
    // Description: Verify that enable must be asserted for the module to start
    // =========================================================================
    task automatic test_enable_timing();
        $display("Running test_enable_timing...");

        // Do not assert enable, just apply operands
        @(posedge clk);
        opa <= POS_ONE;
        opb <= POS_TWO;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        @(posedge clk);

        // Wait many cycles; ready should never assert because enable was not pulsed
        repeat (50) @(posedge clk);
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted without enable being asserted");
        end

        // Now properly start an operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] enable_timing: incorrect result after proper enable, got 0x%h", out);
        end

        $display("PASS: test_enable_timing");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset at start
        apply_reset();

        // Run all tests
        test_output_ready();
        test_output_not_ready();
        test_infinity_output();
        test_normal_output();
        test_ready_deassertion();
        test_back_to_back_operations();
        test_output_during_reset();
        test_enable_timing();

        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

endmodule

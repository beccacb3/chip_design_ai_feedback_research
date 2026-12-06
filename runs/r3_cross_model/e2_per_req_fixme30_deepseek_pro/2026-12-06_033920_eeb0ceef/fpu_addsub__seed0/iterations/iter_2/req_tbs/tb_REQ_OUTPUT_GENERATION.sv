`timescale 1ns / 1ps

module tb_REQ_OUTPUT_GENERATION;

    // DUT signals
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

    // Clock generation
    always #5 clk = ~clk;

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF  = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] QNAN     = 64'h7FF8000000000000;
    localparam [63:0] SNAN     = 64'h7FF0000000000001;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;
    localparam [63:0] NEG_ONE  = 64'hBFF0000000000000;
    localparam [63:0] POS_TWO  = 64'h4000000000000000;
    localparam [63:0] NEG_TWO  = 64'hC000000000000000;

    // Rounding modes
    localparam [1:0] ROUND_NEAREST = 2'b00;
    localparam [1:0] ROUND_ZERO    = 2'b01;
    localparam [1:0] ROUND_POSINF  = 2'b10;
    localparam [1:0] ROUND_NEGINF  = 2'b11;

    // Task to apply reset
    task apply_reset;
    begin
        rst    <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        opa    <= 64'h0;
        opb    <= 64'h0;
        repeat(5) @(posedge clk);
        rst    <= 1'b0;
        repeat(2) @(posedge clk);
    end
    endtask

    // Task to start an operation and wait for ready
    // Keeps enable asserted and operands stable until ready is observed
    task start_and_wait;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
    begin
        integer timeout;
        // Drive inputs on negedge to avoid races with DUT sampling
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rm;
        @(negedge clk);  // Hold for at least one full cycle

        // Wait for ready with timeout, keeping enable asserted
        timeout = 0;
        while (!ready && timeout < 200) begin
            @(posedge clk);
            timeout = timeout + 1;
        end

        // Deassert enable after ready or timeout
        enable <= 1'b0;

        if (timeout >= 200) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal");
        end
    end
    endtask

    // Task to start an operation and keep enable asserted without waiting for ready
    task start_op_keep_enable;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
    begin
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rm;
        @(negedge clk);
    end
    endtask

    // Check if a value is infinity (positive or negative)
    function automatic is_inf;
        input [63:0] val;
    begin
        is_inf = (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    end
    endfunction

    // Check if a value is NaN
    function automatic is_nan;
        input [63:0] val;
    begin
        is_nan = (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    end
    endfunction

    // Check if a value is zero (positive or negative)
    function automatic is_zero;
        input [63:0] val;
    begin
        is_zero = (val[62:52] == 11'h0) && (val[51:0] == 52'h0);
    end
    endfunction

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // =============================================
        // Test 1: output_ready - Normal operation produces ready
        // =============================================
        $display("Test 1: output_ready - Normal addition");
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: ready not asserted after normal operation");
        end
        // Check that output is not infinity (should be 3.0)
        if (is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: output is infinity, expected normal result");
        end
        $display("PASS: output_ready - ready asserted, normal output produced");

        // =============================================
        // Test 2: output_not_ready - Ready not asserted before pipeline completes
        // =============================================
        $display("Test 2: output_not_ready - Ready not asserted immediately");
        apply_reset();
        // Start operation and keep enable asserted
        start_op_keep_enable(POS_ONE, NEG_ONE, 1'b0, ROUND_NEAREST);
        // Check that ready is not asserted in the first few cycles while enable is high
        repeat(2) @(posedge clk);
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready asserted too early (cycle 1-2)");
        end
        repeat(2) @(posedge clk);
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready asserted too early (cycle 3-4)");
        end
        // Now wait for ready with enable still asserted
        begin
            integer timeout2;
            timeout2 = 0;
            while (!ready && timeout2 < 200) begin
                @(posedge clk);
                timeout2 = timeout2 + 1;
            end
            if (timeout2 >= 200) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready not asserted after pipeline completion");
            end
        end
        // Deassert enable after ready
        enable <= 1'b0;
        $display("PASS: output_not_ready - ready asserted only after pipeline completion");

        // =============================================
        // Test 3: infinity_output - Infinity input produces infinity output
        // =============================================
        $display("Test 3: infinity_output - Positive infinity + normal");
        apply_reset();
        start_and_wait(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted");
        end
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: output is not infinity when input is infinity");
        end
        // Check sign: positive infinity + positive = positive infinity
        if (out[63] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: sign bit incorrect for positive infinity result");
        end
        $display("PASS: infinity_output - positive infinity input produces positive infinity output");

        // Test 3b: Negative infinity input
        $display("Test 3b: infinity_output - Negative infinity + normal");
        apply_reset();
        start_and_wait(NEG_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted for negative infinity");
        end
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: output is not infinity when input is negative infinity");
        end
        if (out[63] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: sign bit incorrect for negative infinity result");
        end
        $display("PASS: infinity_output - negative infinity input produces negative infinity output");

        // Test 3c: Both operands infinity (same sign)
        $display("Test 3c: infinity_output - Both operands positive infinity");
        apply_reset();
        start_and_wait(POS_INF, POS_INF, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted for both infinity");
        end
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: output is not infinity when both inputs are infinity");
        end
        if (out[63] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: sign bit incorrect for positive infinity + positive infinity");
        end
        $display("PASS: infinity_output - both positive infinity inputs produce positive infinity output");

        // Test 3d: Infinity minus infinity (should be NaN)
        $display("Test 3d: infinity_output - Positive infinity minus positive infinity");
        apply_reset();
        start_and_wait(POS_INF, POS_INF, 1'b1, ROUND_NEAREST); // subtraction
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted for inf - inf");
        end
        // Infinity minus infinity should produce NaN (not infinity)
        if (is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: inf - inf produced infinity, expected NaN");
        end
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: inf - inf did not produce NaN");
        end
        $display("PASS: infinity_output - inf - inf produces NaN (not infinity)");

        // =============================================
        // Test 4: normal_output - Normal operands produce normal result
        // =============================================
        $display("Test 4: normal_output - Normal addition");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted");
        end
        if (is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: output is infinity, expected normal result");
        end
        if (is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: output is NaN, expected normal result");
        end
        // 1.0 + 2.0 = 3.0
        // IEEE 754 double: 3.0 = 0x4008000000000000
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 + 2.0 != 3.0, got %h", out);
        end
        $display("PASS: normal_output - 1.0 + 2.0 = 3.0");

        // Test 4b: Normal subtraction
        $display("Test 4b: normal_output - Normal subtraction");
        apply_reset();
        start_and_wait(POS_TWO, POS_ONE, 1'b1, ROUND_NEAREST); // 2.0 - 1.0
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted for subtraction");
        end
        if (is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: subtraction output is infinity");
        end
        if (is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: subtraction output is NaN");
        end
        // 2.0 - 1.0 = 1.0
        if (out !== POS_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 2.0 - 1.0 != 1.0, got %h", out);
        end
        $display("PASS: normal_output - 2.0 - 1.0 = 1.0");

        // Test 4c: Normal result with zero
        $display("Test 4c: normal_output - Addition with zero");
        apply_reset();
        start_and_wait(POS_ONE, POS_ZERO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted for zero addition");
        end
        if (out !== POS_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 + 0.0 != 1.0, got %h", out);
        end
        $display("PASS: normal_output - 1.0 + 0.0 = 1.0");

        // Test 4d: Normal result with negative numbers
        $display("Test 4d: normal_output - Negative number addition");
        apply_reset();
        start_and_wait(NEG_ONE, NEG_TWO, 1'b0, ROUND_NEAREST); // -1.0 + -2.0 = -3.0
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted for negative addition");
        end
        // -3.0 = 0xC008000000000000
        if (out !== 64'hC008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: -1.0 + -2.0 != -3.0, got %h", out);
        end
        $display("PASS: normal_output - -1.0 + -2.0 = -3.0");

        // =============================================
        // Test 5: NaN input produces NaN output
        // =============================================
        $display("Test 5: NaN input produces NaN output");
        apply_reset();
        start_and_wait(QNAN, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN input: ready not asserted");
        end
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN input: output is not NaN when input is NaN");
        end
        $display("PASS: NaN input produces NaN output");

        // Test 5b: Both NaN inputs
        $display("Test 5b: Both NaN inputs");
        apply_reset();
        start_and_wait(QNAN, SNAN, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Both NaN: ready not asserted");
        end
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Both NaN: output is not NaN");
        end
        $display("PASS: Both NaN inputs produce NaN output");

        // =============================================
        // Test 6: Zero operands
        // =============================================
        $display("Test 6: Zero + Zero");
        apply_reset();
        start_and_wait(POS_ZERO, POS_ZERO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Zero+Zero: ready not asserted");
        end
        if (!is_zero(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Zero+Zero: output is not zero");
        end
        $display("PASS: Zero + Zero = Zero");

        // Test 6b: Positive zero + Negative zero
        $display("Test 6b: +0 + -0");
        apply_reset();
        start_and_wait(POS_ZERO, NEG_ZERO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +0 + -0: ready not asserted");
        end
        if (!is_zero(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +0 + -0: output is not zero");
        end
        $display("PASS: +0 + -0 = Zero");

        // =============================================
        // Test 7: Rounding modes with normal output
        // =============================================
        $display("Test 7: Round to zero mode");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_ZERO);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round zero: ready not asserted");
        end
        if (is_inf(out) || is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round zero: unexpected special value");
        end
        $display("PASS: Round to zero mode produces normal output");

        // Test 7b: Round to +inf
        $display("Test 7b: Round to +inf mode");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_POSINF);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round +inf: ready not asserted");
        end
        if (is_inf(out) || is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round +inf: unexpected special value");
        end
        $display("PASS: Round to +inf mode produces normal output");

        // Test 7c: Round to -inf
        $display("Test 7c: Round to -inf mode");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEGINF);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round -inf: ready not asserted");
        end
        if (is_inf(out) || is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round -inf: unexpected special value");
        end
        $display("PASS: Round to -inf mode produces normal output");

        // =============================================
        // Test 8: Overflow producing infinity
        // =============================================
        $display("Test 8: Overflow producing infinity");
        apply_reset();
        // Maximum normal number: 0x7FEFFFFFFFFFFFFF
        // Adding something large should overflow to infinity
        start_and_wait(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Overflow: ready not asserted");
        end
        // Should produce infinity
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Overflow: output is not infinity, got %h", out);
        end
        $display("PASS: Overflow produces infinity output");

        // =============================================
        // Test 9: Underflow producing zero
        // =============================================
        $display("Test 9: Underflow producing zero");
        apply_reset();
        // Minimum subnormal: 0x0000000000000001
        // Subtracting itself should underflow to zero
        start_and_wait(64'h0000000000000001, 64'h0000000000000001, 1'b1, ROUND_NEAREST);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Underflow: ready not asserted");
        end
        if (!is_zero(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Underflow: output is not zero, got %h", out);
        end
        $display("PASS: Underflow produces zero output");

        // =============================================
        // Test 10: Multiple operations in sequence
        // =============================================
        $display("Test 10: Multiple operations in sequence");
        apply_reset();
        
        // First operation
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op1: 1.0 + 2.0 != 3.0, got %h", out);
        end
        
        // Second operation
        start_and_wait(POS_TWO, POS_ONE, 1'b1, ROUND_NEAREST);
        if (out !== POS_ONE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op2: 2.0 - 1.0 != 1.0, got %h", out);
        end
        
        // Third operation with infinity
        start_and_wait(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op3: infinity + 1.0 != infinity");
        end
        
        $display("PASS: Multiple operations in sequence work correctly");

        // =============================================
        // Test 11: Enable deasserted after operation - output remains stable
        // =============================================
        $display("Test 11: Enable deasserted after operation");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        
        // After ready, keep enable low and check that output remains stable
        repeat(5) @(posedge clk);
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output changed after ready with enable low");
        end
        $display("PASS: Output remains stable after ready with enable deasserted");

        // =============================================
        // Test 12: Reset during operation
        // =============================================
        $display("Test 12: Reset during operation");
        apply_reset();
        // Start operation with enable asserted
        @(negedge clk);
        enable <= 1'b1;
        opa    <= POS_ONE;
        opb    <= POS_TWO;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        @(negedge clk);
        // Wait a couple cycles then reset
        repeat(3) @(posedge clk);
        rst <= 1'b1;
        repeat(3) @(posedge clk);
        rst <= 1'b0;
        enable <= 1'b0;
        repeat(2) @(posedge clk);
        
        // After reset, ready should be low
        if (ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted after reset during operation");
        end
        $display("PASS: Reset during operation clears ready");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

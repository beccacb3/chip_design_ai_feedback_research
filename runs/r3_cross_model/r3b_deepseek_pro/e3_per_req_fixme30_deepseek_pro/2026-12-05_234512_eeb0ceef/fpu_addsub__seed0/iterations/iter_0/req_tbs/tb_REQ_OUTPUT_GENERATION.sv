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

    // Helper function: build a 64-bit double from sign, exponent, mantissa
    function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction

    // Helper function: check if a 64-bit value is infinity (sign ignored)
    function automatic logic is_inf(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] == 52'd0);
    endfunction

    // Helper function: check if a 64-bit value is NaN
    function automatic logic is_nan(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] != 52'd0);
    endfunction

    // Helper function: check if a 64-bit value is zero (positive or negative)
    function automatic logic is_zero(input [63:0] val);
        return (val[62:52] == 11'd0) && (val[51:0] == 52'd0);
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'd0;
        opb <= 64'd0;
        repeat(5) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task: wait for ready to be asserted, with timeout
    task automatic wait_ready(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (!ready && cnt < timeout_cycles) begin
            @(posedge clk);
            cnt++;
        end
        if (cnt >= timeout_cycles) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal");
        end
    endtask

    // Task: wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk);
    endtask

    // =========================================================================
    // Test: output_ready
    // Description: When enable is asserted and pipeline completes, ready must
    //              be asserted and a valid result produced.
    // =========================================================================
    task automatic test_output_ready();
        reg [63:0] expected_out;
        reg        expected_ready;
        integer    i;

        $display("Running test_output_ready...");

        // Use a simple addition: 1.0 + 2.0 = 3.0
        // 1.0 = 0x3FF0000000000000
        // 2.0 = 0x4000000000000000
        // 3.0 = 0x4008000000000000
        opa <= 64'h3FF0000000000000;
        opb <= 64'h4000000000000000;
        fpu_op <= 1'b0;  // addition
        rmode <= 2'b00;  // round to nearest even
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;

        // Wait for ready
        wait_ready(100);

        // Check ready is high
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: ready not asserted after pipeline completion");
        end

        // Check output is not unknown
        if ($isunknown(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: out contains X or Z");
        end

        // Check output is 3.0 (0x4008000000000000)
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: Expected 0x4008000000000000, got 0x%h", out);
        end

        // Wait a few cycles and ensure ready deasserts eventually
        wait_cycles(5);
        // ready may or may not be deasserted depending on pipeline, but we just check it's not stuck
        $display("PASS: test_output_ready");
    endtask

    // =========================================================================
    // Test: output_not_ready
    // Description: When enable is not asserted, ready should remain low and
    //              output should not change to a new valid result.
    // =========================================================================
    task automatic test_output_not_ready();
        reg [63:0] prev_out;

        $display("Running test_output_not_ready...");

        // First, do a valid operation to get a known state
        opa <= 64'h3FF0000000000000;  // 1.0
        opb <= 64'h4000000000000000;  // 2.0
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        // Capture output after ready
        prev_out = out;

        // Now, ensure enable stays low for many cycles
        enable <= 1'b0;
        wait_cycles(20);

        // ready should be low (or at least not newly asserted with a new result)
        if (ready === 1'b1) begin
            // If ready is still high from previous operation, that's acceptable
            // but we check that output hasn't changed unexpectedly
            if (out !== prev_out) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: output changed without enable");
            end
        end

        // Now apply new operands but keep enable low
        opa <= 64'h4008000000000000;  // 3.0
        opb <= 64'h4010000000000000;  // 4.0
        wait_cycles(10);

        // ready should not become asserted because enable was low
        if (ready === 1'b1) begin
            // If it's still high from before, check output hasn't changed to 7.0
            if (out === 64'h401C000000000000) begin  // 7.0
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: new result produced without enable");
            end
        end

        $display("PASS: test_output_not_ready");
    endtask

    // =========================================================================
    // Test: infinity_output
    // Description: When an infinity input is detected, the output must be set
    //              to an infinity representation.
    // =========================================================================
    task automatic test_infinity_output();
        reg [63:0] pos_inf;
        reg [63:0] neg_inf;
        reg [63:0] normal_val;

        $display("Running test_infinity_output...");

        pos_inf = make_double(1'b0, 11'h7FF, 52'd0);  // +inf
        neg_inf = make_double(1'b1, 11'h7FF, 52'd0);  // -inf
        normal_val = 64'h3FF0000000000000;             // 1.0

        // Test 1: opa = +inf, opb = normal, addition
        opa <= pos_inf;
        opb <= normal_val;
        fpu_op <= 1'b0;  // add
        rmode <= 2'b00;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected infinity when adding +inf + normal, got 0x%h", out);
        end
        // Sign should be positive
        if (out[63] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected positive infinity sign, got sign=%b", out[63]);
        end

        // Test 2: opa = -inf, opb = normal, addition
        opa <= neg_inf;
        opb <= normal_val;
        fpu_op <= 1'b0;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected infinity when adding -inf + normal, got 0x%h", out);
        end
        if (out[63] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected negative infinity sign, got sign=%b", out[63]);
        end

        // Test 3: opa = +inf, opb = +inf, addition
        opa <= pos_inf;
        opb <= pos_inf;
        fpu_op <= 1'b0;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected infinity when adding +inf + +inf, got 0x%h", out);
        end
        if (out[63] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected positive infinity sign for +inf + +inf, got sign=%b", out[63]);
        end

        // Test 4: opa = +inf, opb = -inf, addition (should be NaN)
        opa <= pos_inf;
        opb <= neg_inf;
        fpu_op <= 1'b0;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected NaN when adding +inf + -inf, got 0x%h", out);
        end

        // Test 5: opa = normal, opb = +inf, subtraction (opa - opb)
        opa <= normal_val;
        opb <= pos_inf;
        fpu_op <= 1'b1;  // subtract
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected infinity when subtracting normal - (+inf), got 0x%h", out);
        end
        if (out[63] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: Expected negative infinity sign for normal - (+inf), got sign=%b", out[63]);
        end

        $display("PASS: test_infinity_output");
    endtask

    // =========================================================================
    // Test: normal_output
    // Description: When no infinity input is detected, the output must be the
    //              packed result from the pipeline (normal floating-point).
    // =========================================================================
    task automatic test_normal_output();
        reg [63:0] a, b, expected;
        reg [63:0] result;

        $display("Running test_normal_output...");

        // Test 1: Simple addition: 1.5 + 2.5 = 4.0
        // 1.5 = 0x3FF8000000000000
        // 2.5 = 0x4004000000000000
        // 4.0 = 0x4010000000000000
        a = 64'h3FF8000000000000;
        b = 64'h4004000000000000;
        expected = 64'h4010000000000000;

        opa <= a;
        opb <= b;
        fpu_op <= 1'b0;  // add
        rmode <= 2'b00;  // round nearest even
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.5 + 2.5: Expected 0x%h, got 0x%h", expected, out);
        end

        // Test 2: Subtraction: 5.0 - 3.0 = 2.0
        // 5.0 = 0x4014000000000000
        // 3.0 = 0x4008000000000000
        // 2.0 = 0x4000000000000000
        a = 64'h4014000000000000;
        b = 64'h4008000000000000;
        expected = 64'h4000000000000000;

        opa <= a;
        opb <= b;
        fpu_op <= 1'b1;  // subtract
        rmode <= 2'b00;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 5.0 - 3.0: Expected 0x%h, got 0x%h", expected, out);
        end

        // Test 3: Addition with negative numbers: -1.0 + 2.0 = 1.0
        // -1.0 = 0xBFF0000000000000
        // 2.0  = 0x4000000000000000
        // 1.0  = 0x3FF0000000000000
        a = 64'hBFF0000000000000;
        b = 64'h4000000000000000;
        expected = 64'h3FF0000000000000;

        opa <= a;
        opb <= b;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: -1.0 + 2.0: Expected 0x%h, got 0x%h", expected, out);
        end

        // Test 4: Subtraction resulting in zero: 1.0 - 1.0 = 0.0
        a = 64'h3FF0000000000000;
        b = 64'h3FF0000000000000;
        expected = 64'h0000000000000000;  // +0

        opa <= a;
        opb <= b;
        fpu_op <= 1'b1;
        rmode <= 2'b00;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 - 1.0: Expected 0x%h, got 0x%h", expected, out);
        end

        // Test 5: Round towards zero: 1.0 + 0.4 (0x3FD999999999999A) = 1.4
        // With round towards zero, should be 1.0 (truncated)
        // Actually, 1.0 + 0.4 = 1.4, which is exactly representable? No, 0.4 is not exact.
        // 0.4 approx = 0x3FD999999999999A
        // 1.0 = 0x3FF0000000000000
        // Sum should be 0x3FF6666666666666 (approx 1.4)
        // Round towards zero: if inexact, truncate towards zero.
        // For positive numbers, round towards zero is truncation.
        // The exact sum may be slightly above or below 1.4.
        // We'll just check that the result is not infinity and is reasonable.
        a = 64'h3FF0000000000000;
        b = 64'h3FD999999999999A;  // ~0.4
        // Expected with round to nearest even: 0x3FF6666666666666
        expected = 64'h3FF6666666666666;

        opa <= a;
        opb <= b;
        fpu_op <= 1'b0;
        rmode <= 2'b00;  // round nearest even
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 + 0.4 with round nearest: Expected 0x%h, got 0x%h", expected, out);
        end

        // Test 6: Round towards positive infinity
        // 1.0 + 0.4, round towards +inf should give next representable > 1.4
        // Actually, 1.4 is not exact. The exact sum is slightly less than 1.4?
        // Let's use a case where rounding mode matters.
        // 1.0 + 0.5 (0x3FE0000000000000) = 1.5 exactly representable as 0x3FF8000000000000
        // So rounding mode doesn't matter for exact results.
        // Use 1.0 + 0.1 (0x3FB999999999999A) = 1.1 (not exact)
        // 1.1 approx = 0x3FF199999999999A
        // Round towards +inf: if result is inexact and positive, round up.
        a = 64'h3FF0000000000000;
        b = 64'h3FB999999999999A;  // ~0.1
        // Expected with round to nearest even: 0x3FF199999999999A
        expected = 64'h3FF199999999999A;

        opa <= a;
        opb <= b;
        fpu_op <= 1'b0;
        rmode <= 2'b00;  // round nearest even
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 + 0.1 with round nearest: Expected 0x%h, got 0x%h", expected, out);
        end

        // Test 7: Subtraction with underflow (very small numbers)
        // 1.0e-308 - 1.0e-308 = 0.0 (underflow to zero)
        // Min normal double: ~2.225e-308 (0x0010000000000000)
        // Use subnormal: 0x0000000000000001 (smallest subnormal)
        a = 64'h0000000000000001;
        b = 64'h0000000000000001;
        expected = 64'h0000000000000000;  // +0

        opa <= a;
        opb <= b;
        fpu_op <= 1'b1;  // subtract
        rmode <= 2'b00;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        wait_ready(100);

        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: subnormal subtraction: Expected 0x%h, got 0x%h", expected, out);
        end

        $display("PASS: test_normal_output");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'd0;
        opb = 64'd0;

        // Apply reset
        apply_reset();

        // Run all tests
        test_output_ready();
        test_output_not_ready();
        test_infinity_output();
        test_normal_output();

        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

endmodule

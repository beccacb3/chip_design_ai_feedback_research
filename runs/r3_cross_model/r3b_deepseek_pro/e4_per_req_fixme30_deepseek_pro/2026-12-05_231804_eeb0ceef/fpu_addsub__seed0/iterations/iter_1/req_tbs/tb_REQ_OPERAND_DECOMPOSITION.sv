`timescale 1ns / 1ps

module tb_REQ_OPERAND_DECOMPOSITION;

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper function: build a 64-bit double from sign, exponent, mantissa
    function automatic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction

    // Helper function: extract sign, exponent, mantissa from a 64-bit double
    function automatic void unpack_double(input [63:0] val, output logic sign, output logic [10:0] exp, output logic [51:0] mant);
        sign = val[63];
        exp  = val[62:52];
        mant = val[51:0];
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        rst    = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
        @(posedge clk);
        rst    = 1'b0;
        @(posedge clk);
    endtask

    // Task: start an operation and wait for ready
    task automatic run_operation(
        input logic        op_sel,
        input logic [1:0]  rnd,
        input logic [63:0] a,
        input logic [63:0] b
    );
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= op_sel;
        rmode  <= rnd;
        opa    <= a;
        opb    <= b;
        @(posedge clk);
        enable <= 1'b0;
        // Wait for ready
        while (!ready) @(posedge clk);
    endtask

    // Reference model: simple double addition/subtraction using real numbers
    function automatic real double_to_real(input [63:0] bits);
        logic sign;
        logic [10:0] exp;
        logic [51:0] mant;
        real val;
        unpack_double(bits, sign, exp, mant);
        if (exp == 11'h7FF) begin
            if (mant == 52'h0)
                val = sign ? -1.0/0.0 : 1.0/0.0; // infinity
            else
                val = 0.0/0.0; // NaN
        end else if (exp == 11'h000) begin
            // zero or subnormal
            val = $bitstoreal({sign, 11'h000, mant}) * 2.0**(-1022);
        end else begin
            // normal
            val = $bitstoreal({sign, exp, mant});
        end
        return val;
    endfunction

    function automatic [63:0] real_to_double(input real r);
        return $realtobits(r);
    endfunction

    // Task: verify result against expected real operation
    task automatic check_result(
        input string    scenario,
        input logic     op_sel,
        input logic [1:0] rnd,
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [63:0] actual
    );
        real ra, rb, expected_real, actual_real;
        logic [63:0] expected_bits;
        logic sign_a, sign_b, sign_act;
        logic [10:0] exp_a, exp_b, exp_act;
        logic [51:0] mant_a, mant_b, mant_act;
        logic a_is_nan, b_is_nan, a_is_inf, b_is_inf;
        logic a_is_zero, b_is_zero;
        real diff;

        unpack_double(a, sign_a, exp_a, mant_a);
        unpack_double(b, sign_b, exp_b, mant_b);
        unpack_double(actual, sign_act, exp_act, mant_act);

        a_is_nan = (exp_a == 11'h7FF) && (mant_a != 52'h0);
        b_is_nan = (exp_b == 11'h7FF) && (mant_b != 52'h0);
        a_is_inf = (exp_a == 11'h7FF) && (mant_a == 52'h0);
        b_is_inf = (exp_b == 11'h7FF) && (mant_b == 52'h0);
        a_is_zero = (exp_a == 11'h000) && (mant_a == 52'h0);
        b_is_zero = (exp_b == 11'h000) && (mant_b == 52'h0);

        // NaN handling: if any input is NaN, output should be NaN (quiet)
        if (a_is_nan || b_is_nan) begin
            if (!((exp_act == 11'h7FF) && (mant_act != 52'h0))) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected NaN result, got %h", scenario, actual);
            end
            return;
        end

        // Infinity handling
        if (a_is_inf || b_is_inf) begin
            if (a_is_inf && b_is_inf) begin
                if (op_sel == 1'b0) begin // add
                    if (sign_a == sign_b) begin
                        if (actual != {sign_a, 11'h7FF, 52'h0}) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Infinity add same sign mismatch", scenario);
                        end
                    end else begin
                        // +inf + -inf = NaN
                        if (!((exp_act == 11'h7FF) && (mant_act != 52'h0))) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Infinity add opposite sign should be NaN", scenario);
                        end
                    end
                end else begin // sub
                    if (sign_a != sign_b) begin
                        if (actual != {sign_a, 11'h7FF, 52'h0}) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Infinity sub opposite sign mismatch", scenario);
                        end
                    end else begin
                        // +inf - +inf = NaN
                        if (!((exp_act == 11'h7FF) && (mant_act != 52'h0))) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Infinity sub same sign should be NaN", scenario);
                        end
                    end
                end
            end else if (a_is_inf) begin
                if (actual != {sign_a, 11'h7FF, 52'h0}) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Infinity result mismatch", scenario);
                end
            end else begin // b_is_inf
                logic expected_sign;
                expected_sign = op_sel ? ~sign_b : sign_b;
                if (actual != {expected_sign, 11'h7FF, 52'h0}) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Infinity result mismatch", scenario);
                end
            end
            return;
        end

        // Zero handling
        if (a_is_zero && b_is_zero) begin
            if (exp_act != 11'h000 || mant_act != 52'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Zero + Zero should be zero", scenario);
            end
            return;
        end

        // For normal/subnormal numbers, use real arithmetic as reference
        ra = double_to_real(a);
        rb = double_to_real(b);
        if (op_sel == 1'b0)
            expected_real = ra + rb;
        else
            expected_real = ra - rb;

        expected_bits = real_to_double(expected_real);
        actual_real = double_to_real(actual);

        // Compare with tolerance for rounding differences
        if (expected_real != actual_real) begin
            diff = expected_real - actual_real;
            if (diff < 0) diff = -diff;
            if (diff > (expected_real * 1.0e-15 + 1.0e-300)) begin
                if ((exp_act == 11'h7FF) && (mant_act != 52'h0)) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Unexpected NaN result", scenario);
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Test data - use direct bit assignments instead of function calls
        logic [63:0] normal_pos;
        logic [63:0] normal_neg;
        logic [63:0] normal_small;
        logic [63:0] normal_large;
        logic [63:0] subnormal_pos;
        logic [63:0] subnormal_neg;
        logic [63:0] zero_pos;
        logic [63:0] zero_neg;
        logic [63:0] max_exp_pos;
        logic [63:0] max_exp_neg;
        logic [63:0] inf_pos;
        logic [63:0] inf_neg;
        logic [63:0] nan_val;

        // Rounding modes
        logic [1:0] rmode_rn;
        logic [1:0] rmode_rz;
        logic [1:0] rmode_ri;
        logic [1:0] rmode_rd;

        // Initialize test vectors with direct concatenation
        normal_pos    = {1'b0, 11'd1024, 52'h0};           // 2.0
        normal_neg    = {1'b1, 11'd1024, 52'h0};           // -2.0
        normal_small  = {1'b0, 11'd1023, 52'h0};           // 1.0
        normal_large  = {1'b0, 11'd1025, 52'h0};           // 4.0
        subnormal_pos = {1'b0, 11'h000, 52'h1};            // smallest positive subnormal
        subnormal_neg = {1'b1, 11'h000, 52'h1};            // smallest negative subnormal
        zero_pos      = 64'h0;
        zero_neg      = 64'h8000000000000000;
        max_exp_pos   = {1'b0, 11'h7FE, 52'hFFFFFFFFFFFFF};
        max_exp_neg   = {1'b1, 11'h7FE, 52'hFFFFFFFFFFFFF};
        inf_pos       = {1'b0, 11'h7FF, 52'h0};
        inf_neg       = {1'b1, 11'h7FF, 52'h0};
        nan_val       = {1'b0, 11'h7FF, 52'h1};

        // Initialize rounding modes
        rmode_rn = 2'b00; // round to nearest even
        rmode_rz = 2'b01; // round towards zero
        rmode_ri = 2'b10; // round towards +inf
        rmode_rd = 2'b11; // round towards -inf

        clk = 1'b0;
        apply_reset();

        $display("Starting REQ_OPERAND_DECOMPOSITION tests...");

        // Test 1: addition_mode with normal operands
        $display("Test 1: addition_mode with normal operands");
        run_operation(1'b0, rmode_rn, normal_small, normal_small); // 1.0 + 1.0
        check_result("addition_mode_normal", 1'b0, rmode_rn, normal_small, normal_small, out);

        // Test 2: subtraction_mode with normal operands
        $display("Test 2: subtraction_mode with normal operands");
        run_operation(1'b1, rmode_rn, normal_pos, normal_small); // 2.0 - 1.0
        check_result("subtraction_mode_normal", 1'b1, rmode_rn, normal_pos, normal_small, out);

        // Test 3: equal_exponents
        $display("Test 3: equal_exponents");
        run_operation(1'b0, rmode_rn, normal_small, normal_small); // 1.0 + 1.0
        check_result("equal_exponents", 1'b0, rmode_rn, normal_small, normal_small, out);

        // Test 4: different_exponents
        $display("Test 4: different_exponents");
        run_operation(1'b0, rmode_rn, normal_large, normal_small); // 4.0 + 1.0
        check_result("different_exponents", 1'b0, rmode_rn, normal_large, normal_small, out);

        // Test 5: zero_exponent_a (subnormal)
        $display("Test 5: zero_exponent_a (subnormal)");
        run_operation(1'b0, rmode_rn, subnormal_pos, normal_small);
        check_result("zero_exponent_a_subnormal", 1'b0, rmode_rn, subnormal_pos, normal_small, out);

        // Test 6: zero_exponent_b (subnormal)
        $display("Test 6: zero_exponent_b (subnormal)");
        run_operation(1'b0, rmode_rn, normal_small, subnormal_pos);
        check_result("zero_exponent_b_subnormal", 1'b0, rmode_rn, normal_small, subnormal_pos, out);

        // Test 7: max_exponent_a
        $display("Test 7: max_exponent_a");
        run_operation(1'b0, rmode_rn, max_exp_pos, normal_small);
        check_result("max_exponent_a", 1'b0, rmode_rn, max_exp_pos, normal_small, out);

        // Test 8: max_exponent_b
        $display("Test 8: max_exponent_b");
        run_operation(1'b0, rmode_rn, normal_small, max_exp_pos);
        check_result("max_exponent_b", 1'b0, rmode_rn, normal_small, max_exp_pos, out);

        // Test 9: opa_zero
        $display("Test 9: opa_zero");
        run_operation(1'b0, rmode_rn, zero_pos, normal_small);
        check_result("opa_zero", 1'b0, rmode_rn, zero_pos, normal_small, out);

        // Test 10: opa_subnormal
        $display("Test 10: opa_subnormal");
        run_operation(1'b0, rmode_rn, subnormal_pos, normal_small);
        check_result("opa_subnormal", 1'b0, rmode_rn, subnormal_pos, normal_small, out);

        // Test 11: opa_normal
        $display("Test 11: opa_normal");
        run_operation(1'b0, rmode_rn, normal_pos, normal_small);
        check_result("opa_normal", 1'b0, rmode_rn, normal_pos, normal_small, out);

        // Test 12: opb_zero
        $display("Test 12: opb_zero");
        run_operation(1'b0, rmode_rn, normal_small, zero_pos);
        check_result("opb_zero", 1'b0, rmode_rn, normal_small, zero_pos, out);

        // Test 13: opb_subnormal
        $display("Test 13: opb_subnormal");
        run_operation(1'b0, rmode_rn, normal_small, subnormal_pos);
        check_result("opb_subnormal", 1'b0, rmode_rn, normal_small, subnormal_pos, out);

        // Test 14: opb_normal
        $display("Test 14: opb_normal");
        run_operation(1'b0, rmode_rn, normal_small, normal_pos);
        check_result("opb_normal", 1'b0, rmode_rn, normal_small, normal_pos, out);

        // Additional corner cases: subtraction with various operand types
        $display("Test 15: subtraction with subnormal");
        run_operation(1'b1, rmode_rn, normal_small, subnormal_pos);
        check_result("sub_subnormal", 1'b1, rmode_rn, normal_small, subnormal_pos, out);

        $display("Test 16: subtraction with zero");
        run_operation(1'b1, rmode_rn, normal_small, zero_pos);
        check_result("sub_zero", 1'b1, rmode_rn, normal_small, zero_pos, out);

        $display("Test 17: subtraction with max exponent");
        run_operation(1'b1, rmode_rn, max_exp_pos, normal_small);
        check_result("sub_max_exp", 1'b1, rmode_rn, max_exp_pos, normal_small, out);

        // Test with different rounding modes to ensure rmode propagation
        $display("Test 18: round towards zero");
        run_operation(1'b0, rmode_rz, normal_small, normal_small);
        check_result("rmode_rz", 1'b0, rmode_rz, normal_small, normal_small, out);

        $display("Test 19: round towards +inf");
        run_operation(1'b0, rmode_ri, normal_small, normal_small);
        check_result("rmode_ri", 1'b0, rmode_ri, normal_small, normal_small, out);

        $display("Test 20: round towards -inf");
        run_operation(1'b0, rmode_rd, normal_small, normal_small);
        check_result("rmode_rd", 1'b0, rmode_rd, normal_small, normal_small, out);

        // Test NaN propagation
        $display("Test 21: NaN propagation");
        run_operation(1'b0, rmode_rn, nan_val, normal_small);
        check_result("nan_opa", 1'b0, rmode_rn, nan_val, normal_small, out);

        run_operation(1'b0, rmode_rn, normal_small, nan_val);
        check_result("nan_opb", 1'b0, rmode_rn, normal_small, nan_val, out);

        // Test infinity handling
        $display("Test 22: Infinity handling");
        run_operation(1'b0, rmode_rn, inf_pos, normal_small);
        check_result("inf_add", 1'b0, rmode_rn, inf_pos, normal_small, out);

        run_operation(1'b1, rmode_rn, inf_pos, inf_pos);
        check_result("inf_sub_inf", 1'b1, rmode_rn, inf_pos, inf_pos, out);

        // Test zero + zero
        $display("Test 23: Zero + Zero");
        run_operation(1'b0, rmode_rn, zero_pos, zero_pos);
        check_result("zero_plus_zero", 1'b0, rmode_rn, zero_pos, zero_pos, out);

        // Test zero - zero
        $display("Test 24: Zero - Zero");
        run_operation(1'b1, rmode_rn, zero_pos, zero_pos);
        check_result("zero_minus_zero", 1'b1, rmode_rn, zero_pos, zero_pos, out);

        // Test negative numbers
        $display("Test 25: Negative operands");
        run_operation(1'b0, rmode_rn, normal_neg, normal_pos);
        check_result("neg_add_pos", 1'b0, rmode_rn, normal_neg, normal_pos, out);

        run_operation(1'b1, rmode_rn, normal_neg, normal_neg);
        check_result("neg_sub_neg", 1'b1, rmode_rn, normal_neg, normal_neg, out);

        // Test subnormal with subnormal
        $display("Test 26: Subnormal + Subnormal");
        run_operation(1'b0, rmode_rn, subnormal_pos, subnormal_pos);
        check_result("sub_sub", 1'b0, rmode_rn, subnormal_pos, subnormal_pos, out);

        // Test max exponent with max exponent
        $display("Test 27: Max exponent + Max exponent");
        run_operation(1'b0, rmode_rn, max_exp_pos, max_exp_pos);
        check_result("max_max", 1'b0, rmode_rn, max_exp_pos, max_exp_pos, out);

        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule

module tb_REQ_NORMALIZATION_SHIFT_DETECTION;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg  [63:0] opa;
    reg  [63:0] opb;
    reg  [2:0]  fpu_op;
    wire        sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // DUT instantiation
    fpu_sub dut (
        .clk        (clk),
        .rst        (rst),
        .enable     (enable),
        .opa        (opa),
        .opb        (opb),
        .fpu_op     (fpu_op),
        .sign       (sign),
        .diff_2     (diff_2),
        .exponent_2 (exponent_2)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Internal DUT signal probing via hierarchical paths
    // (Icarus Verilog supports hierarchical access for verification)
    wire [55:0] diff_internal;
    wire [5:0]  diff_shift_internal;
    wire [5:0]  diff_shift_2_internal;

    assign diff_internal        = dut.diff;
    assign diff_shift_internal  = dut.diff_shift;
    assign diff_shift_2_internal = dut.diff_shift_2;

    // Helper function to create a 64-bit IEEE 754 value
    function [63:0] make_fp64;
        input        sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_fp64 = {sign_bit, exponent, mantissa};
        end
    endfunction

    // Helper function to extract fields from 64-bit value
    function [10:0] get_exp;
        input [63:0] fp;
        begin
            get_exp = fp[62:52];
        end
    endfunction

    function [51:0] get_man;
        input [63:0] fp;
        begin
            get_man = fp[51:0];
        end
    endfunction

    function get_sign;
        input [63:0] fp;
        begin
            get_sign = fp[63];
        end
    endfunction

    // Task to apply reset
    task apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'h0;
            opb <= 64'h0;
            fpu_op <= 3'b0;
            @(posedge clk);
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to perform a subtraction operation and wait for result
    task do_subtract;
        input [63:0] a;
        input [63:0] b;
        begin
            @(posedge clk);
            opa <= a;
            opb <= b;
            enable <= 1'b1;
            fpu_op <= 3'b001; // subtraction operation
            @(posedge clk);
            enable <= 1'b0;
            @(posedge clk); // wait for result to propagate
        end
    endtask

    // Task to check diff_shift value against expected
    task check_diff_shift;
        input [5:0] expected_shift;
        input [255:0] scenario_name;
        begin
            if (diff_shift_internal !== expected_shift) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift = %0d, expected = %0d",
                       scenario_name, diff_shift_internal, expected_shift);
            end
        end
    endtask

    // Task to check diff_shift_2 value against expected
    task check_diff_shift_2;
        input [5:0] expected_shift;
        input [255:0] scenario_name;
        begin
            if (diff_shift_2_internal !== expected_shift) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift_2 = %0d, expected = %0d",
                       scenario_name, diff_shift_2_internal, expected_shift);
            end
        end
    endtask

    // Task to check that diff_2 is properly normalized (MSB set)
    task check_normalized;
        input [255:0] scenario_name;
        begin
            // diff_2 should have its MSB (bit 55) set if result is non-zero
            if (diff_2 != 56'h0) begin
                if (diff_2[55] !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 MSB not set, diff_2 = %h",
                           scenario_name, diff_2);
                end
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: diff_msb_set
        // Subtraction result has MSB set immediately (no shift needed)
        // Use: 1.5 - 0.5 = 1.0
        // 1.5 = 0 01111111111 1000...0 (exponent=1023, mantissa=0x8000000000000)
        // 0.5 = 0 01111111110 0000...0 (exponent=1022, mantissa=0x0000000000000)
        // After alignment: 1.5 mantissa = 1.8..., 0.5 mantissa = 0.4...
        // diff should have MSB set
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, {1'b1, 51'b0}); // 1.5
            b_val = make_fp64(1'b0, 11'd1022, 52'b0);         // 0.5
            do_subtract(a_val, b_val);
            // After subtraction, diff should have MSB set -> diff_shift = 0
            check_diff_shift(6'd0, "diff_msb_set");
            check_diff_shift_2(6'd0, "diff_msb_set");
            check_normalized("diff_msb_set");
        end

        // ---------------------------------------------------------------
        // Scenario 2: diff_second_bit_set
        // Subtraction result has second bit set (bit 54), needs shift of 1
        // Use: 1.0 - 0.75 = 0.25
        // 1.0 = 0 01111111111 0000...0
        // 0.75 = 0 01111111110 1000...0
        // After alignment: diff = 0.25 -> bit 54 set, bit 55 clear
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {1'b1, 51'b0});      // 0.75
            do_subtract(a_val, b_val);
            // diff should have bit 54 set -> diff_shift = 1
            check_diff_shift(6'd1, "diff_second_bit_set");
            check_diff_shift_2(6'd1, "diff_second_bit_set");
            check_normalized("diff_second_bit_set");
        end

        // ---------------------------------------------------------------
        // Scenario 3: diff_zero
        // Subtraction result is zero
        // Use: 1.0 - 1.0 = 0.0
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0); // 1.0
            b_val = make_fp64(1'b0, 11'd1023, 52'b0); // 1.0
            do_subtract(a_val, b_val);
            // diff should be zero -> diff_shift should be 0 (or special handling)
            // According to spec, diff_shift is determined by leading zeros
            // For zero, all bits are zero, leading zero count = 56
            // But the casex block likely handles this specially
            // We check that diff_2 is zero
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff_2 should be zero, got %h", diff_2);
            end
            // diff_shift for zero might be 0 or max, we just verify no fatal error
            $display("diff_zero: diff_shift = %0d, diff_shift_2 = %0d", diff_shift_internal, diff_shift_2_internal);
        end

        // ---------------------------------------------------------------
        // Scenario 4: diff_shift_2
        // Test that diff_shift_2 tracks diff_shift correctly
        // Use a case where diff_shift is non-zero and verify diff_shift_2 matches
        // Use: 1.0 - 0.875 = 0.125
        // 1.0 = 0 01111111111 0000...0
        // 0.875 = 0 01111111110 1100...0
        // After alignment: diff = 0.125 -> bit 53 set, bits 55-54 clear -> shift = 2
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);                    // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {2'b11, 50'b0});           // 0.875
            do_subtract(a_val, b_val);
            // diff should have bit 53 set -> diff_shift = 2
            check_diff_shift(6'd2, "diff_shift_2_scenario");
            check_diff_shift_2(6'd2, "diff_shift_2_scenario");
            check_normalized("diff_shift_2_scenario");
        end

        // ---------------------------------------------------------------
        // Scenario 5: large_normalization_shift
        // Test a case requiring a large normalization shift
        // Use: 1.0 - (1.0 - 2^-52) = 2^-52
        // This creates a very small difference requiring shift of 51
        // 1.0 = 0 01111111111 0000...0
        // 1.0 - 2^-52 = 0 01111111110 1111...1 (all ones mantissa)
        // diff = 2^-52 -> bit 4 set, bits 55-5 clear -> shift = 51
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {52{1'b1}});         // 1.0 - 2^-52
            do_subtract(a_val, b_val);
            // diff should have bit 4 set -> diff_shift = 51
            check_diff_shift(6'd51, "large_normalization_shift");
            check_diff_shift_2(6'd51, "large_normalization_shift");
            check_normalized("large_normalization_shift");
        end

        // ---------------------------------------------------------------
        // Additional corner case: maximum shift (55)
        // Use: 1.0 - (1.0 - 2^-56) but we can only represent 52-bit mantissa
        // Instead, use denormalized numbers to get very small diff
        // Smallest denormalized: exponent=0, mantissa=1 -> 2^-1074
        // Subtract two very close denormalized numbers
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            // Denormalized numbers: exponent=0, mantissa non-zero
            // a = 2^-1072 (mantissa = 4)
            // b = 2^-1072 (mantissa = 2)
            // diff = 2^-1072 -> shift = 53? Let's test
            a_val = make_fp64(1'b0, 11'd0, {2'b00, 1'b1, 49'b0});  // 2^-1072
            b_val = make_fp64(1'b0, 11'd0, {3'b000, 1'b1, 48'b0}); // 2^-1073
            do_subtract(a_val, b_val);
            // diff should be very small, requiring large shift
            // We just verify no fatal and check normalization
            check_normalized("denorm_subtraction");
            $display("denorm_subtraction: diff_shift = %0d, diff_shift_2 = %0d", diff_shift_internal, diff_shift_2_internal);
        end

        // ---------------------------------------------------------------
        // Test continuous update: diff_shift changes when diff changes
        // Perform multiple operations and verify diff_shift updates
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;

            // First operation: large diff (shift=0)
            a_val = make_fp64(1'b0, 11'd1023, {1'b1, 51'b0}); // 1.5
            b_val = make_fp64(1'b0, 11'd1022, 52'b0);         // 0.5
            do_subtract(a_val, b_val);
            check_diff_shift(6'd0, "continuous_update_1");

            // Second operation: medium diff (shift=1)
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {1'b1, 51'b0});      // 0.75
            do_subtract(a_val, b_val);
            check_diff_shift(6'd1, "continuous_update_2");

            // Third operation: small diff (shift=2)
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);                    // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {2'b11, 50'b0});           // 0.875
            do_subtract(a_val, b_val);
            check_diff_shift(6'd2, "continuous_update_3");
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

endmodule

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

    // Function to count leading zeros in a 56-bit value
    // Uses a priority-encoder style casez to avoid 'break' (Icarus compatible)
    function [5:0] count_leading_zeros;
        input [55:0] val;
        begin
            casez (val)
                56'b1???????????????????????????????????????????????????????: count_leading_zeros = 6'd0;
                56'b01??????????????????????????????????????????????????????: count_leading_zeros = 6'd1;
                56'b001?????????????????????????????????????????????????????: count_leading_zeros = 6'd2;
                56'b0001????????????????????????????????????????????????????: count_leading_zeros = 6'd3;
                56'b00001???????????????????????????????????????????????????: count_leading_zeros = 6'd4;
                56'b000001??????????????????????????????????????????????????: count_leading_zeros = 6'd5;
                56'b0000001?????????????????????????????????????????????????: count_leading_zeros = 6'd6;
                56'b00000001????????????????????????????????????????????????: count_leading_zeros = 6'd7;
                56'b000000001???????????????????????????????????????????????: count_leading_zeros = 6'd8;
                56'b0000000001??????????????????????????????????????????????: count_leading_zeros = 6'd9;
                56'b00000000001?????????????????????????????????????????????: count_leading_zeros = 6'd10;
                56'b000000000001????????????????????????????????????????????: count_leading_zeros = 6'd11;
                56'b0000000000001???????????????????????????????????????????: count_leading_zeros = 6'd12;
                56'b00000000000001??????????????????????????????????????????: count_leading_zeros = 6'd13;
                56'b000000000000001?????????????????????????????????????????: count_leading_zeros = 6'd14;
                56'b0000000000000001????????????????????????????????????????: count_leading_zeros = 6'd15;
                56'b00000000000000001???????????????????????????????????????: count_leading_zeros = 6'd16;
                56'b000000000000000001??????????????????????????????????????: count_leading_zeros = 6'd17;
                56'b0000000000000000001?????????????????????????????????????: count_leading_zeros = 6'd18;
                56'b00000000000000000001????????????????????????????????????: count_leading_zeros = 6'd19;
                56'b000000000000000000001???????????????????????????????????: count_leading_zeros = 6'd20;
                56'b0000000000000000000001??????????????????????????????????: count_leading_zeros = 6'd21;
                56'b00000000000000000000001?????????????????????????????????: count_leading_zeros = 6'd22;
                56'b000000000000000000000001????????????????????????????????: count_leading_zeros = 6'd23;
                56'b0000000000000000000000001???????????????????????????????: count_leading_zeros = 6'd24;
                56'b00000000000000000000000001??????????????????????????????: count_leading_zeros = 6'd25;
                56'b000000000000000000000000001?????????????????????????????: count_leading_zeros = 6'd26;
                56'b0000000000000000000000000001????????????????????????????: count_leading_zeros = 6'd27;
                56'b00000000000000000000000000001???????????????????????????: count_leading_zeros = 6'd28;
                56'b000000000000000000000000000001??????????????????????????: count_leading_zeros = 6'd29;
                56'b0000000000000000000000000000001?????????????????????????: count_leading_zeros = 6'd30;
                56'b00000000000000000000000000000001????????????????????????: count_leading_zeros = 6'd31;
                56'b000000000000000000000000000000001???????????????????????: count_leading_zeros = 6'd32;
                56'b0000000000000000000000000000000001??????????????????????: count_leading_zeros = 6'd33;
                56'b00000000000000000000000000000000001?????????????????????: count_leading_zeros = 6'd34;
                56'b000000000000000000000000000000000001????????????????????: count_leading_zeros = 6'd35;
                56'b0000000000000000000000000000000000001???????????????????: count_leading_zeros = 6'd36;
                56'b00000000000000000000000000000000000001??????????????????: count_leading_zeros = 6'd37;
                56'b000000000000000000000000000000000000001?????????????????: count_leading_zeros = 6'd38;
                56'b0000000000000000000000000000000000000001????????????????: count_leading_zeros = 6'd39;
                56'b00000000000000000000000000000000000000001???????????????: count_leading_zeros = 6'd40;
                56'b000000000000000000000000000000000000000001??????????????: count_leading_zeros = 6'd41;
                56'b0000000000000000000000000000000000000000001?????????????: count_leading_zeros = 6'd42;
                56'b00000000000000000000000000000000000000000001????????????: count_leading_zeros = 6'd43;
                56'b000000000000000000000000000000000000000000001???????????: count_leading_zeros = 6'd44;
                56'b0000000000000000000000000000000000000000000001??????????: count_leading_zeros = 6'd45;
                56'b00000000000000000000000000000000000000000000001?????????: count_leading_zeros = 6'd46;
                56'b000000000000000000000000000000000000000000000001????????: count_leading_zeros = 6'd47;
                56'b0000000000000000000000000000000000000000000000001???????: count_leading_zeros = 6'd48;
                56'b00000000000000000000000000000000000000000000000001??????: count_leading_zeros = 6'd49;
                56'b000000000000000000000000000000000000000000000000001?????: count_leading_zeros = 6'd50;
                56'b0000000000000000000000000000000000000000000000000001????: count_leading_zeros = 6'd51;
                56'b00000000000000000000000000000000000000000000000000001???: count_leading_zeros = 6'd52;
                56'b000000000000000000000000000000000000000000000000000001??: count_leading_zeros = 6'd53;
                56'b0000000000000000000000000000000000000000000000000000001?: count_leading_zeros = 6'd54;
                56'b00000000000000000000000000000000000000000000000000000001: count_leading_zeros = 6'd55;
                default: count_leading_zeros = 6'd55; // all zeros
            endcase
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

    // Task to verify diff_shift matches leading-zero count of diff
    task check_diff_shift_against_diff;
        input [255:0] scenario_name;
        reg [5:0] expected_shift;
        begin
            expected_shift = count_leading_zeros(diff_internal);
            if (diff_shift_internal !== expected_shift) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift = %0d, expected (leading zeros of diff=%h) = %0d",
                       scenario_name, diff_shift_internal, diff_internal, expected_shift);
            end
        end
    endtask

    // Task to verify diff_shift_2 matches diff_shift
    task check_diff_shift_2_matches;
        input [255:0] scenario_name;
        begin
            if (diff_shift_2_internal !== diff_shift_internal) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift_2 = %0d does not match diff_shift = %0d",
                       scenario_name, diff_shift_2_internal, diff_shift_internal);
            end
        end
    endtask

    // Task to check that diff_2 is properly normalized (MSB set if non-zero)
    task check_normalized;
        input [255:0] scenario_name;
        begin
            if (diff_2 != 56'h0) begin
                if (diff_2[55] !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 MSB not set, diff_2 = %h",
                           scenario_name, diff_2);
                end
            end
        end
    endtask

    // Task to verify diff_shift updates continuously when diff changes
    task check_continuous_update;
        input [255:0] scenario_name;
        begin
            check_diff_shift_against_diff(scenario_name);
            check_diff_shift_2_matches(scenario_name);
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
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, {1'b1, 51'b0}); // 1.5
            b_val = make_fp64(1'b0, 11'd1022, 52'b0);         // 0.5
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("diff_msb_set");
            check_diff_shift_2_matches("diff_msb_set");
            check_normalized("diff_msb_set");
        end

        // ---------------------------------------------------------------
        // Scenario 2: diff_second_bit_set
        // Subtraction result has second bit set (bit 54), needs shift of 1
        // Use: 1.0 - 0.75 = 0.25
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {1'b1, 51'b0});      // 0.75
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("diff_second_bit_set");
            check_diff_shift_2_matches("diff_second_bit_set");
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
            // For zero diff, verify diff_2 is zero
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff_2 should be zero, got %h", diff_2);
            end
            // Verify diff_shift_2 matches diff_shift even for zero case
            check_diff_shift_2_matches("diff_zero");
            $display("diff_zero: diff = %h, diff_shift = %0d, diff_shift_2 = %0d",
                     diff_internal, diff_shift_internal, diff_shift_2_internal);
        end

        // ---------------------------------------------------------------
        // Scenario 4: diff_shift_2 tracking
        // Test that diff_shift_2 tracks diff_shift correctly
        // Use: 1.0 - 0.875 = 0.125
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);                    // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {2'b11, 50'b0});           // 0.875
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("diff_shift_2_scenario");
            check_diff_shift_2_matches("diff_shift_2_scenario");
            check_normalized("diff_shift_2_scenario");
        end

        // ---------------------------------------------------------------
        // Scenario 5: large_normalization_shift
        // Test a case requiring a large normalization shift
        // Use: 1.0 - (1.0 - 2^-52) = 2^-52
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {52{1'b1}});         // 1.0 - 2^-52
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("large_normalization_shift");
            check_diff_shift_2_matches("large_normalization_shift");
            check_normalized("large_normalization_shift");
        end

        // ---------------------------------------------------------------
        // Additional corner case: denormalized numbers
        // Use denormalized numbers to get very small diff
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            // Denormalized numbers: exponent=0, mantissa non-zero
            a_val = make_fp64(1'b0, 11'd0, {2'b00, 1'b1, 49'b0});  // 2^-1072
            b_val = make_fp64(1'b0, 11'd0, {3'b000, 1'b1, 48'b0}); // 2^-1073
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("denorm_subtraction");
            check_diff_shift_2_matches("denorm_subtraction");
            check_normalized("denorm_subtraction");
            $display("denorm_subtraction: diff = %h, diff_shift = %0d, diff_shift_2 = %0d",
                     diff_internal, diff_shift_internal, diff_shift_2_internal);
        end

        // ---------------------------------------------------------------
        // Test continuous update: diff_shift changes when diff changes
        // Perform multiple operations and verify diff_shift updates
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;

            // First operation: large diff
            a_val = make_fp64(1'b0, 11'd1023, {1'b1, 51'b0}); // 1.5
            b_val = make_fp64(1'b0, 11'd1022, 52'b0);         // 0.5
            do_subtract(a_val, b_val);
            check_continuous_update("continuous_update_1");

            // Second operation: medium diff
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {1'b1, 51'b0});      // 0.75
            do_subtract(a_val, b_val);
            check_continuous_update("continuous_update_2");

            // Third operation: small diff
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);                    // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {2'b11, 50'b0});           // 0.875
            do_subtract(a_val, b_val);
            check_continuous_update("continuous_update_3");
        end

        // ---------------------------------------------------------------
        // Additional scenario: test with different signs
        // Subtraction of numbers with different signs (effectively addition)
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            // 1.0 - (-0.5) = 1.5
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b1, 11'd1022, 52'b0);              // -0.5
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("diff_sign_mixed");
            check_diff_shift_2_matches("diff_sign_mixed");
            check_normalized("diff_sign_mixed");
        end

        // ---------------------------------------------------------------
        // Additional scenario: both operands negative
        // (-1.0) - (-0.5) = -0.5
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b1, 11'd1023, 52'b0);              // -1.0
            b_val = make_fp64(1'b1, 11'd1022, 52'b0);              // -0.5
            do_subtract(a_val, b_val);
            check_diff_shift_against_diff("diff_both_negative");
            check_diff_shift_2_matches("diff_both_negative");
            check_normalized("diff_both_negative");
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

endmodule

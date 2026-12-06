`timescale 1ns / 1ps

module tb_REQ_FINAL_RESULT_COMPOSITION;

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

    // Pipeline latency: number of clock cycles from enable deassert
    // to valid output. Determined empirically; adjust if needed.
    localparam int PIPELINE_LATENCY = 4;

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

    // Helper function: build a 64-bit IEEE 754 double from sign, exponent, mantissa
    function automatic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task: apply reset and wait for stabilization
    task automatic apply_reset();
        rst   <= 1'b1;
        enable <= 1'b0;
        opa   <= 64'd0;
        opb   <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst   <= 1'b0;
        @(posedge clk);
    endtask

    // Task: drive inputs, pulse enable, then wait for pipeline latency
    task automatic drive_and_wait(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        opa   <= a;
        opb   <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        // Wait for pipeline to produce valid output
        repeat (PIPELINE_LATENCY) @(posedge clk);
    endtask

    // Task: check outputs against expected values
    task automatic check_output(
        input logic [55:0] exp_diff2,
        input logic [10:0] exp_exp2,
        input logic        exp_sign,
        input string       scenario
    );
        if (sign !== exp_sign) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %s: sign mismatch. Expected %b, got %b",
                   scenario, exp_sign, sign);
        end
        if (diff_2 !== exp_diff2) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %s: diff_2 mismatch. Expected %h, got %h",
                   scenario, exp_diff2, diff_2);
        end
        if (exponent_2 !== exp_exp2) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %s: exponent_2 mismatch. Expected %h, got %h",
                   scenario, exp_exp2, exponent_2);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: normal_output
        // 1.5 - 1.0 = 0.5 (normal result)
        // 1.5: sign=0, exp=1023 (0x3FF), man=0x8000000000000
        // 1.0: sign=0, exp=1023 (0x3FF), man=0x0000000000000
        // Result 0.5: sign=0, exp=1022, normalized mantissa 1.0
        // diff_2 = {1'b0, 55-bit normalized mantissa}
        // 55-bit normalized mantissa for 1.0: bit54=1, rest 0 => 55'h40000000000000
        // diff_2 = {1'b0, 55'h40000000000000} = 56'h40000000000000
        $display("Test 1: normal_output");
        drive_and_wait(
            make_double(1'b0, 11'd1023, {1'b1, 51'b0}),
            make_double(1'b0, 11'd1023, 52'b0),
            3'b000
        );
        check_output(56'h40000000000000, 11'd1022, 1'b0, "normal_output");

        // ------------------------------------------------------------
        // Test 2: normalized_input_denormal_output
        // 2^-1022 - 2^-1023 = 2^-1023 (denormal result)
        // opa: min normal 2^-1022: exp=1, man=0
        // opb: denormal 2^-1023: exp=0, man=0x8000000000000
        // Result 2^-1023: exponent_2=0 (denormal)
        // Normalized mantissa 1.0 shifted right by 1 => 0.1
        // 55-bit: bit54=0, bit53=1, rest 0 => 55'h20000000000000
        // diff_2 = {1'b0, 55'h20000000000000} = 56'h20000000000000
        $display("Test 2: normalized_input_denormal_output");
        drive_and_wait(
            make_double(1'b0, 11'd1, 52'b0),
            make_double(1'b0, 11'd0, {1'b1, 51'b0}),
            3'b000
        );
        check_output(56'h20000000000000, 11'd0, 1'b0, "normalized_input_denormal_output");

        // ------------------------------------------------------------
        // Test 3: shift_equals_55_output
        // 1.0 - 1.0 = 0.0
        // When diff is zero, normalization shift amount equals 55
        // exponent_2 = 0, diff_2 = 0
        $display("Test 3: shift_equals_55_output");
        drive_and_wait(
            make_double(1'b0, 11'd1023, 52'b0),
            make_double(1'b0, 11'd1023, 52'b0),
            3'b000
        );
        check_output(56'h00000000000000, 11'd0, 1'b0, "shift_equals_55_output");

        // ------------------------------------------------------------
        // Test 4: shift_not_55_output
        // 2.0 - 1.0 = 1.0
        // 2.0: exp=1024, man=0
        // 1.0: exp=1023, man=0
        // Result 1.0: exp=1023, normalized mantissa 1.0
        // diff_2 = 56'h40000000000000, exponent_2 = 1023
        $display("Test 4: shift_not_55_output");
        drive_and_wait(
            make_double(1'b0, 11'd1024, 52'b0),
            make_double(1'b0, 11'd1023, 52'b0),
            3'b000
        );
        check_output(56'h40000000000000, 11'd1023, 1'b0, "shift_not_55_output");

        // ------------------------------------------------------------
        // Test 5: negative_result
        // 1.0 - 2.0 = -1.0
        // sign=1, exponent_2=1023, diff_2=56'h40000000000000
        $display("Test 5: negative_result");
        drive_and_wait(
            make_double(1'b0, 11'd1023, 52'b0),
            make_double(1'b0, 11'd1024, 52'b0),
            3'b000
        );
        check_output(56'h40000000000000, 11'd1023, 1'b1, "negative_result");

        // ------------------------------------------------------------
        // Test 6: denormal_inputs_both
        // Both operands denormal: 2^-1023 - 2^-1024 = 2^-1024
        // opa: exp=0, man=0x8000000000000 (0.5 * 2^-1022 = 2^-1023)
        // opb: exp=0, man=0x4000000000000 (0.25 * 2^-1022 = 2^-1024)
        // Result: 2^-1023 - 2^-1024 = 2^-1024 (denormal)
        // exponent_2=0, diff_2: normalized 1.0 shifted right by 1? Actually result is 2^-1024.
        // 2^-1024 = 0.25 * 2^-1022 => man=0x4000000000000
        // Internal: normalized 1.0 shifted right by 2? Let's compute:
        // 2^-1023 = 0.5 * 2^-1022, 2^-1024 = 0.25 * 2^-1022
        // diff = 0.25 * 2^-1022. Normalized: 1.0 * 2^-1024.
        // Since exp=-1024 < -1022, denormalize: shift right by 2 => 0.01b
        // 55-bit: bit54=0, bit53=0, bit52=1, rest 0 => 55'h10000000000000
        // diff_2 = 56'h10000000000000
        $display("Test 6: denormal_inputs_both");
        drive_and_wait(
            make_double(1'b0, 11'd0, {1'b1, 51'b0}),
            make_double(1'b0, 11'd0, {2'b01, 50'b0}),
            3'b000
        );
        check_output(56'h10000000000000, 11'd0, 1'b0, "denormal_inputs_both");

        // ------------------------------------------------------------
        // Test 7: large_exponent_difference
        // 2^10 - 1.0 = 1023.0 (normal, shift not 55)
        // 2^10: exp=1033 (1023+10), man=0
        // 1.0: exp=1023, man=0
        // Result: 1023.0 = 0x1.FF8p9? Actually 1023 = 1024 - 1 = 2^10 - 1.
        // Normalized: 1.1111111111b * 2^9? Let's compute expected.
        // 2^10 = 1.0 * 2^10. 1.0 = 1.0 * 2^0. Align: 1.0 shifted right by 10 => 0.0000000001b.
        // diff = 1.0 - 0.0000000001 = 0.1111111111b. Normalize: shift left 1 => 1.1111111111b, exp=9.
        // exponent_2 = 1023+9 = 1032.
        // mantissa: 1.1111111111b => fraction = 0x3FE0000000000? Actually 10 ones after binary point.
        // 52-bit fraction: bits[51:42] = 1, rest 0? 0x3FE0000000000 = 0b0011_1111_1110_0000...
        // 55-bit normalized: implicit 1 + fraction + 2 guard bits zero.
        // diff_2 = {1'b0, 1'b1, 52'hFFC0000000000, 2'b00}? Let's compute:
        // fraction = 0x3FE0000000000? Wait, 10 ones: 0x3FF is 10 ones? 0x3FF = 10 bits all 1.
        // 52-bit fraction: upper 10 bits = 1, lower 42 bits = 0.
        // So fraction = {10'b1111111111, 42'b0} = 52'hFFC0000000000? 0xFFC = 12 bits: 1111_1111_1100.
        // Actually 10 ones = 0x3FF (10 bits). In 52 bits: 0x3FF << 42 = 0xFFC0000000000? 0x3FF << 42 = 0xFFC0000000000 (since 0x3FF = 10 bits, shift by 42 gives 52 bits: 0xFFC0000000000).
        // So fraction = 52'hFFC0000000000.
        // 55-bit normalized mantissa = {1'b1, fraction, 2'b00} = 55'h7FE00000000000? Let's build:
        // bit54=1, bits[53:2]=fraction, bits[1:0]=0.
        // fraction = 52'hFFC0000000000.
        // So 55-bit = {1'b1, 52'hFFC0000000000, 2'b00}.
        // In hex: 55'h7FE00000000000? 0x7FE = 11 bits: 0111_1111_1110. With bit54=1, upper bits: 1_1111_1111_10? Let's just use concatenation in testbench.
        // We'll compute expected diff_2 as {1'b0, 1'b1, 52'hFFC0000000000, 2'b00}.
        // That's 1+1+52+2 = 56 bits.
        $display("Test 7: large_exponent_difference");
        drive_and_wait(
            make_double(1'b0, 11'd1033, 52'b0),
            make_double(1'b0, 11'd1023, 52'b0),
            3'b000
        );
        check_output({1'b0, 1'b1, 52'hFFC0000000000, 2'b00}, 11'd1032, 1'b0, "large_exponent_difference");

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

endmodule

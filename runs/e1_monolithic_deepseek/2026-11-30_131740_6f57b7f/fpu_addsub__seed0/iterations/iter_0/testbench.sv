`timescale 1ns/1ps

module tb_fpu_addsub;

// DUT interface
logic clk;
logic rst;
logic enable;
logic fpu_op;
logic [1:0] rmode;
logic [63:0] opa, opb;
logic [63:0] out;
logic ready;

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// DUT instantiation
fpu_addsub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .fpu_op(fpu_op),
    .rmode(rmode),
    .opa(opa),
    .opb(opb),
    .out(out),
    .ready(ready)
);

// Testbench variables
int test_count = 0;
int error_count = 0;
logic [63:0] expected_out;
logic expected_ready;

// Helper function: IEEE 754 double-precision operations
function [63:0] fp_add_sub(input [63:0] a, b, input op, input [1:0] rm);
    logic sign_a, sign_b, sign_r;
    logic [10:0] exp_a, exp_b, exp_r;
    logic [51:0] man_a, man_b, man_r;
    logic [52:0] man_a_full, man_b_full;
    logic [53:0] man_sum;
    logic [10:0] exp_diff;
    logic [63:0] result;
    logic [52:0] man_shifted;
    logic [5:0] shift_amount;
    logic sticky;
    logic [52:0] man_rounded;
    logic [10:0] exp_rounded;
    logic round_up;
    logic [1:0] guard_round;
    
    // Extract components
    sign_a = a[63];
    sign_b = b[63];
    exp_a = a[62:52];
    exp_b = b[62:52];
    man_a = a[51:0];
    man_b = b[51:0];
    
    // Handle special cases
    if ((exp_a == 11'h7FF && man_a != 0) || (exp_b == 11'h7FF && man_b != 0)) begin
        // NaN
        return 64'h7FF8000000000000;
    end
    
    if (exp_a == 11'h7FF && exp_b == 11'h7FF) begin
        // Infinity - Infinity
        if (op == 0) begin
            if (sign_a == sign_b) return {sign_a, 11'h7FF, 52'h0};
            else return 64'h7FF8000000000000;
        end else begin
            if (sign_a != sign_b) return {sign_a, 11'h7FF, 52'h0};
            else return 64'h7FF8000000000000;
        end
    end
    
    if (exp_a == 11'h7FF) return a;
    if (exp_b == 11'h7FF) return b;
    
    // Handle zero
    if (exp_a == 0 && man_a == 0) begin
        if (exp_b == 0 && man_b == 0) begin
            // Both zero
            if (op == 0) return 64'h0;
            else return 64'h0;
        end
        if (op == 0) return b;
        else return {~sign_b, b[62:0]};
    end
    
    if (exp_b == 0 && man_b == 0) begin
        if (op == 0) return a;
        else return a;
    end
    
    // Normalize
    man_a_full = {1'b1, man_a};
    man_b_full = {1'b1, man_b};
    
    // Align exponents
    if (exp_a > exp_b) begin
        exp_diff = exp_a - exp_b;
        if (exp_diff > 53) begin
            man_b_full = 0;
            sticky = 1;
        end else begin
            shift_amount = exp_diff;
            man_shifted = man_b_full >> shift_amount;
            sticky = |(man_b_full & ((53'h1 << shift_amount) - 1));
            man_b_full = man_shifted;
        end
        exp_r = exp_a;
    end else if (exp_b > exp_a) begin
        exp_diff = exp_b - exp_a;
        if (exp_diff > 53) begin
            man_a_full = 0;
            sticky = 1;
        end else begin
            shift_amount = exp_diff;
            man_shifted = man_a_full >> shift_amount;
            sticky = |(man_a_full & ((53'h1 << shift_amount) - 1));
            man_a_full = man_shifted;
        end
        exp_r = exp_b;
    end else begin
        exp_r = exp_a;
        sticky = 0;
    end
    
    // Perform operation
    if (op == 0) begin
        // Addition
        if (sign_a == sign_b) begin
            man_sum = man_a_full + man_b_full;
            sign_r = sign_a;
        end else begin
            if (man_a_full >= man_b_full) begin
                man_sum = man_a_full - man_b_full;
                sign_r = sign_a;
            end else begin
                man_sum = man_b_full - man_a_full;
                sign_r = sign_b;
            end
        end
    end else begin
        // Subtraction
        if (sign_a != sign_b) begin
            man_sum = man_a_full + man_b_full;
            sign_r = sign_a;
        end else begin
            if (man_a_full >= man_b_full) begin
                man_sum = man_a_full - man_b_full;
                sign_r = sign_a;
            end else begin
                man_sum = man_b_full - man_a_full;
                sign_r = ~sign_a;
            end
        end
    end
    
    // Normalize
    if (man_sum[53] == 1) begin
        man_sum = man_sum >> 1;
        exp_r = exp_r + 1;
        sticky = sticky | man_sum[0];
    end else if (man_sum[52] == 0 && man_sum != 0) begin
        while (man_sum[52] == 0) begin
            man_sum = man_sum << 1;
            exp_r = exp_r - 1;
        end
    end
    
    // Rounding
    guard_round = {man_sum[1], man_sum[0]};
    man_rounded = man_sum[52:1];
    
    case (rm)
        2'b00: begin // Round to nearest even
            if (guard_round[1] && (guard_round[0] || man_rounded[0])) round_up = 1;
            else round_up = 0;
        end
        2'b01: begin // Round towards zero
            round_up = 0;
        end
        2'b10: begin // Round towards positive infinity
            if (!sign_r && (guard_round[1] || guard_round[0] || sticky)) round_up = 1;
            else round_up = 0;
        end
        2'b11: begin // Round towards negative infinity
            if (sign_r && (guard_round[1] || guard_round[0] || sticky)) round_up = 1;
            else round_up = 0;
        end
        default: round_up = 0;
    endcase
    
    if (round_up) begin
        man_rounded = man_rounded + 1;
        if (man_rounded[52] == 1) begin
            man_rounded = man_rounded >> 1;
            exp_r = exp_r + 1;
        end
    end
    
    // Check overflow
    if (exp_r >= 11'h7FF) begin
        result = {sign_r, 11'h7FF, 52'h0};
    end else if (exp_r == 0 && man_rounded == 0) begin
        result = {sign_r, 11'h0, 52'h0};
    end else begin
        result = {sign_r, exp_r, man_rounded[51:0]};
    end
    
    return result;
endfunction

// Task to check result
task check_result(input [63:0] expected, input [63:0] actual, input string test_name);
    if (expected !== actual) begin
        $display("FAIL: %s - Expected: %h, Got: %h", test_name, expected, actual);
        $fatal(1, "FAIL: %s", test_name);
    end
endtask

// Task to wait for ready
task wait_for_ready();
    @(posedge clk);
    while (!ready) @(posedge clk);
endtask

// Test procedure
initial begin
    // Initialize
    rst = 1;
    enable = 0;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h0;
    opb = 64'h0;
    
    // Reset
    repeat (2) @(posedge clk);
    rst = 0;
    @(posedge clk);
    
    // Test 1: Basic addition (1.0 + 2.0 = 3.0)
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h4000000000000000; // 2.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
    check_result(expected_out, out, "Basic addition 1.0 + 2.0");
    test_count++;
    
    // Test 2: Basic subtraction (3.0 - 1.0 = 2.0)
    enable = 1;
    fpu_op = 1;
    rmode = 2'b00;
    opa = 64'h4008000000000000; // 3.0
    opb = 64'h3FF0000000000000; // 1.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h4008000000000000, 64'h3FF0000000000000, 1, 2'b00);
    check_result(expected_out, out, "Basic subtraction 3.0 - 1.0");
    test_count++;
    
    // Test 3: Addition with different signs (1.0 + (-2.0) = -1.0)
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'hC000000000000000; // -2.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'hC000000000000000, 0, 2'b00);
    check_result(expected_out, out, "Addition with different signs");
    test_count++;
    
    // Test 4: Subtraction with different signs (1.0 - (-2.0) = 3.0)
    enable = 1;
    fpu_op = 1;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'hC000000000000000; // -2.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'hC000000000000000, 1, 2'b00);
    check_result(expected_out, out, "Subtraction with different signs");
    test_count++;
    
    // Test 5: NaN input
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h7FF8000000000000; // NaN
    opb = 64'h3FF0000000000000; // 1.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00);
    check_result(expected_out, out, "NaN input");
    test_count++;
    
    // Test 6: Infinity input
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h7FF0000000000000; // +Infinity
    opb = 64'h3FF0000000000000; // 1.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
    check_result(expected_out, out, "Infinity input");
    test_count++;
    
    // Test 7: Zero input
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h0; // 0.0
    opb = 64'h3FF0000000000000; // 1.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h0, 64'h3FF0000000000000, 0, 2'b00);
    check_result(expected_out, out, "Zero input");
    test_count++;
    
    // Test 8: Rounding modes - Round towards zero
    enable = 1;
    fpu_op = 0;
    rmode = 2'b01;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h3FE0000000000000; // 0.5
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b01);
    check_result(expected_out, out, "Round towards zero");
    test_count++;
    
    // Test 9: Rounding modes - Round towards positive infinity
    enable = 1;
    fpu_op = 0;
    rmode = 2'b10;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h3FE0000000000000; // 0.5
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b10);
    check_result(expected_out, out, "Round towards positive infinity");
    test_count++;
    
    // Test 10: Rounding modes - Round towards negative infinity
    enable = 1;
    fpu_op = 0;
    rmode = 2'b11;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h3FE0000000000000; // 0.5
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b11);
    check_result(expected_out, out, "Round towards negative infinity");
    test_count++;
    
    // Test 11: Overflow to infinity
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h7FEFFFFFFFFFFFFF; // Max finite
    opb = 64'h7FEFFFFFFFFFFFFF; // Max finite
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00);
    check_result(expected_out, out, "Overflow to infinity");
    test_count++;
    
    // Test 12: Underflow to zero
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h0000000000000001; // Min subnormal
    opb = 64'h8000000000000001; // -Min subnormal
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h0000000000000001, 64'h8000000000000001, 0, 2'b00);
    check_result(expected_out, out, "Underflow to zero");
    test_count++;
    
    // Test 13: Exponent alignment (large exponent difference)
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h7FE0000000000000; // Large number
    opb = 64'h0000000000000001; // Small subnormal
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h7FE0000000000000, 64'h0000000000000001, 0, 2'b00);
    check_result(expected_out, out, "Exponent alignment");
    test_count++;
    
    // Test 14: Negative zero result
    enable = 1;
    fpu_op = 1;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h3FF0000000000000; // 1.0
    @(posedge clk);
    enable = 0;
    wait_for_ready();
    expected_out = fp_add_sub(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
    check_result(expected_out, out, "Subtraction equal numbers");
    test_count++;
    
    // Test 15: Pipeline throughput (multiple operations)
    for (int i = 0; i < 5; i++) begin
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000 + (i * 64'h10000000000000);
        opb = 64'h3FF0000000000000;
        @(posedge clk);
        enable = 0;
        wait_for_ready();
        expected_out = fp_add_sub(opa, opb, 0, 2'b00);
        check_result(expected_out, out, $sformatf("Pipeline test %0d", i));
        test_count++;
    end
    
    // Test 16: Reset behavior
    rst = 1;
    @(posedge clk);
    rst = 0;
    @(posedge clk);
    if (ready !== 0) begin
        $fatal(1, "FAIL: Reset did not clear ready signal");
    end
    test_count++;
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

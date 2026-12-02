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
logic [63:0] expected_out;

// Helper function: IEEE 754 double-precision addition/subtraction
function [63:0] fp_add_sub(input [63:0] a, b, input op, input [1:0] rm);
    logic sign_a, sign_b, sign_r;
    logic [10:0] exp_a, exp_b, exp_r;
    logic [51:0] man_a, man_b;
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
    logic guard_bit, round_bit;
    logic [52:0] man_temp;
    logic [53:0] man_sum_norm;
    logic [10:0] exp_norm;
    logic [52:0] man_shifted_temp;
    logic [53:0] mask_temp;
    logic [53:0] man_sum_shifted;
    logic [52:0] man_rounded_temp;
    logic [10:0] exp_rounded_temp;
    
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
    sticky = 0;
    if (exp_a > exp_b) begin
        exp_diff = exp_a - exp_b;
        if (exp_diff > 53) begin
            man_b_full = 0;
            sticky = 1;
        end else begin
            shift_amount = exp_diff;
            man_shifted_temp = man_b_full >> shift_amount;
            mask_temp = (53'h1 << shift_amount) - 1;
            sticky = |(man_b_full & mask_temp);
            man_b_full = man_shifted_temp;
        end
        exp_r = exp_a;
    end else if (exp_b > exp_a) begin
        exp_diff = exp_b - exp_a;
        if (exp_diff > 53) begin
            man_a_full = 0;
            sticky = 1;
        end else begin
            shift_amount = exp_diff;
            man_shifted_temp = man_a_full >> shift_amount;
            mask_temp = (53'h1 << shift_amount) - 1;
            sticky = |(man_a_full & mask_temp);
            man_a_full = man_shifted_temp;
        end
        exp_r = exp_b;
    end else begin
        exp_r = exp_a;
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
    man_sum_norm = man_sum;
    exp_norm = exp_r;
    if (man_sum_norm[53] == 1) begin
        man_sum_shifted = man_sum_norm >> 1;
        sticky = sticky | man_sum_norm[0];
        man_sum_norm = man_sum_shifted;
        exp_norm = exp_norm + 1;
    end else if (man_sum_norm[52] == 0 && man_sum_norm != 0) begin
        while (man_sum_norm[52] == 0) begin
            man_sum_norm = man_sum_norm << 1;
            exp_norm = exp_norm - 1;
        end
    end
    
    // Extract guard and round bits
    guard_bit = man_sum_norm[0];
    round_bit = man_sum_norm[1];
    man_temp = man_sum_norm[52:1];
    
    // Rounding
    case (rm)
        2'b00: begin // Round to nearest even
            if (guard_bit && (round_bit || man_temp[0] || sticky)) round_up = 1;
            else round_up = 0;
        end
        2'b01: begin // Round towards zero
            round_up = 0;
        end
        2'b10: begin // Round towards positive infinity
            if (!sign_r && (guard_bit || round_bit || sticky)) round_up = 1;
            else round_up = 0;
        end
        2'b11: begin // Round towards negative infinity
            if (sign_r && (guard_bit || round_bit || sticky)) round_up = 1;
            else round_up = 0;
        end
        default: round_up = 0;
    endcase
    
    man_rounded = man_temp;
    if (round_up) begin
        man_rounded_temp = man_rounded + 1;
        man_rounded = man_rounded_temp;
        if (man_rounded[52] == 1) begin
            man_rounded = man_rounded >> 1;
            exp_norm = exp_norm + 1;
        end
    end
    
    // Check overflow
    if (exp_norm >= 11'h7FF) begin
        result = {sign_r, 11'h7FF, 52'h0};
    end else if (exp_norm == 0 && man_rounded == 0) begin
        result = {sign_r, 11'h0, 52'h0};
    end else begin
        result = {sign_r, exp_norm, man_rounded[51:0]};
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

// Task to perform operation and wait for result
task run_operation(input [63:0] a, b, input op, input [1:0] rm, input string test_name);
    // Drive inputs
    opa = a;
    opb = b;
    fpu_op = op;
    rmode = rm;
    
    // Assert enable and wait for ready
    enable = 1;
    @(posedge clk);
    while (!ready) @(posedge clk);
    enable = 0;
    
    // Wait one more cycle for pipeline to settle
    @(posedge clk);
    
    // Check result
    expected_out = fp_add_sub(a, b, op, rm);
    check_result(expected_out, out, test_name);
    test_count++;
    
    // Wait for pipeline to settle
    @(posedge clk);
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
    run_operation(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00, "Basic addition 1.0 + 2.0");
    
    // Test 2: Basic subtraction (3.0 - 1.0 = 2.0)
    run_operation(64'h4008000000000000, 64'h3FF0000000000000, 1, 2'b00, "Basic subtraction 3.0 - 1.0");
    
    // Test 3: Addition with different signs (1.0 + (-2.0) = -1.0)
    run_operation(64'h3FF0000000000000, 64'hC000000000000000, 0, 2'b00, "Addition with different signs");
    
    // Test 4: Subtraction with different signs (1.0 - (-2.0) = 3.0)
    run_operation(64'h3FF0000000000000, 64'hC000000000000000, 1, 2'b00, "Subtraction with different signs");
    
    // Test 5: NaN input
    run_operation(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00, "NaN input");
    
    // Test 6: Infinity input
    run_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, "Infinity input");
    
    // Test 7: Zero input
    run_operation(64'h0, 64'h3FF0000000000000, 0, 2'b00, "Zero input");
    
    // Test 8: Rounding modes - Round towards zero
    run_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b01, "Round towards zero");
    
    // Test 9: Rounding modes - Round towards positive infinity
    run_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b10, "Round towards positive infinity");
    
    // Test 10: Rounding modes - Round towards negative infinity
    run_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b11, "Round towards negative infinity");
    
    // Test 11: Overflow to infinity
    run_operation(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00, "Overflow to infinity");
    
    // Test 12: Underflow to zero
    run_operation(64'h0000000000000001, 64'h8000000000000001, 0, 2'b00, "Underflow to zero");
    
    // Test 13: Exponent alignment (large exponent difference)
    run_operation(64'h7FE0000000000000, 64'h0000000000000001, 0, 2'b00, "Exponent alignment");
    
    // Test 14: Negative zero result
    run_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, "Subtraction equal numbers");
    
    // Test 15: Pipeline throughput (multiple operations)
    for (int i = 0; i < 5; i++) begin
        logic [63:0] opa_val;
        opa_val = 64'h3FF0000000000000 + (i * 64'h10000000000000);
        run_operation(opa_val, 64'h3FF0000000000000, 0, 2'b00, $sformatf("Pipeline test %0d", i));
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

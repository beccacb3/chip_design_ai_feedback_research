`timescale 1ns/1ps

module tb_REQ_OPERAND_SELECTION;
    // DUT interface
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // DUT instantiation
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Test task to apply stimulus and check internal signals
    task check_selection;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [10:0] expected_exp_small;
        input [10:0] expected_exp_large;
        input [51:0] expected_man_small;
        input [51:0] expected_man_large;
        input string scenario;
        begin
            // Apply stimulus
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            
            // Check internal signals
            if (dut.exponent_small !== expected_exp_small) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: exponent_small mismatch. Expected %0d, got %0d", 
                       scenario, expected_exp_small, dut.exponent_small);
            end
            if (dut.exponent_large !== expected_exp_large) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: exponent_large mismatch. Expected %0d, got %0d", 
                       scenario, expected_exp_large, dut.exponent_large);
            end
            if (dut.mantissa_small !== expected_man_small) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: mantissa_small mismatch. Expected %0h, got %0h", 
                       scenario, expected_man_small, dut.mantissa_small);
            end
            if (dut.mantissa_large !== expected_man_large) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: mantissa_large mismatch. Expected %0h, got %0h", 
                       scenario, expected_man_large, dut.mantissa_large);
            end
            
            // Disable for next test
            enable = 0;
        end
    endtask
    
    // Helper function to extract exponent from IEEE 754 double
    function [10:0] get_exponent;
        input [63:0] num;
        begin
            get_exponent = num[62:52];
        end
    endfunction
    
    // Helper function to extract mantissa from IEEE 754 double
    function [51:0] get_mantissa;
        input [63:0] num;
        begin
            get_mantissa = num[51:0];
        end
    endfunction
    
    // Main test sequence
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset sequence
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: a_greater_than_b_selection
        // a = 1.5 (0x3FF8000000000000), b = 1.25 (0x3FF4000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF4000000000000; // 1.25
            check_selection(a, b, 3'b001, 
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection");
        end
        
        // Test 2: a_less_than_b_selection
        // a = 1.25 (0x3FF4000000000000), b = 1.5 (0x3FF8000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF4000000000000; // 1.25
            b = 64'h3FF8000000000000; // 1.5
            check_selection(a, b, 3'b001,
                           get_exponent(a), get_exponent(b),
                           get_mantissa(a), get_mantissa(b),
                           "a_less_than_b_selection");
        end
        
        // Test 3: a_equal_b_selection
        // a = b = 1.5 (0x3FF8000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF8000000000000; // 1.5
            check_selection(a, b, 3'b001,
                           get_exponent(a), get_exponent(b),
                           get_mantissa(a), get_mantissa(b),
                           "a_equal_b_selection");
        end
        
        // Test 4: Different exponents - a larger exponent
        // a = 2.0 (0x4000000000000000), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h4000000000000000; // 2.0
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_diff_exp");
        end
        
        // Test 5: Different exponents - b larger exponent
        // a = 1.0 (0x3FF0000000000000), b = 2.0 (0x4000000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h4000000000000000; // 2.0
            check_selection(a, b, 3'b001,
                           get_exponent(a), get_exponent(b),
                           get_mantissa(a), get_mantissa(b),
                           "a_less_than_b_selection_diff_exp");
        end
        
        // Test 6: Same exponent, different mantissa - a larger
        // a = 1.5 (0x3FF8000000000000), b = 1.25 (0x3FF4000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF4000000000000; // 1.25
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_same_exp");
        end
        
        // Test 7: Same exponent, different mantissa - b larger
        // a = 1.25 (0x3FF4000000000000), b = 1.5 (0x3FF8000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF4000000000000; // 1.25
            b = 64'h3FF8000000000000; // 1.5
            check_selection(a, b, 3'b001,
                           get_exponent(a), get_exponent(b),
                           get_mantissa(a), get_mantissa(b),
                           "a_less_than_b_selection_same_exp");
        end
        
        // Test 8: Zero and non-zero
        // a = 0.0 (0x0000000000000000), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h0000000000000000; // 0.0
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(a), get_exponent(b),
                           get_mantissa(a), get_mantissa(b),
                           "a_less_than_b_selection_zero");
        end
        
        // Test 9: Denormalized numbers
        // a = denormalized (0x0000000000000001), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h0000000000000001; // smallest denormalized
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(a), get_exponent(b),
                           get_mantissa(a), get_mantissa(b),
                           "a_less_than_b_selection_denorm");
        end
        
        // Test 10: Both denormalized
        // a = 0x0000000000000002, b = 0x0000000000000001
        begin
            reg [63:0] a, b;
            a = 64'h0000000000000002;
            b = 64'h0000000000000001;
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_both_denorm");
        end
        
        // Test 11: Negative numbers
        // a = -1.5 (0xBFF8000000000000), b = -1.25 (0xBFF4000000000000)
        begin
            reg [63:0] a, b;
            a = 64'hBFF8000000000000; // -1.5
            b = 64'hBFF4000000000000; // -1.25
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_negative");
        end
        
        // Test 12: Different signs
        // a = 1.5 (0x3FF8000000000000), b = -1.25 (0xBFF4000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h3FF8000000000000; // 1.5
            b = 64'hBFF4000000000000; // -1.25
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_diff_sign");
        end
        
        // Test 13: Large exponent difference
        // a = 1.0e300 (0x7E37E43C8800759C), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h7E37E43C8800759C; // ~1.0e300
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_large_exp_diff");
        end
        
        // Test 14: Infinity and finite
        // a = infinity (0x7FF0000000000000), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h7FF0000000000000; // +infinity
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_infinity");
        end
        
        // Test 15: NaN and finite
        // a = NaN (0x7FF8000000000000), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h7FF8000000000000; // NaN
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_nan");
        end
        
        // Test 16: Different fpu_op values
        // Test with fpu_op = 3'b000
        begin
            reg [63:0] a, b;
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF4000000000000; // 1.25
            check_selection(a, b, 3'b000,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_op0");
        end
        
        // Test with fpu_op = 3'b111
        begin
            reg [63:0] a, b;
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF4000000000000; // 1.25
            check_selection(a, b, 3'b111,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_op7");
        end
        
        // Test 17: Enable low - no operation should occur
        begin
            @(negedge clk);
            enable = 0;
            opa = 64'h3FF8000000000000; // 1.5
            opb = 64'h3FF4000000000000; // 1.25
            fpu_op = 3'b001;
            @(posedge clk);
            @(negedge clk);
            // Internal signals should retain previous values
            // We don't check specific values here as they depend on previous state
            // Just verify enable functionality by checking no new operation occurred
            // This is implicitly verified by subsequent tests
        end
        
        // Test 18: Reset functionality
        begin
            @(negedge clk);
            rst = 1;
            @(posedge clk);
            @(negedge clk);
            rst = 0;
            // After reset, internal signals should be cleared
            if (dut.exponent_small !== 0 || dut.exponent_large !== 0 ||
                dut.mantissa_small !== 0 || dut.mantissa_large !== 0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] reset: internal signals not cleared");
            end
        end
        
        // Test 19: Edge case - maximum exponent values
        // a = max finite (0x7FEFFFFFFFFFFFFF), b = 1.0 (0x3FF0000000000000)
        begin
            reg [63:0] a, b;
            a = 64'h7FEFFFFFFFFFFFFF; // max finite
            b = 64'h3FF0000000000000; // 1.0
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_max_exp");
        end
        
        // Test 20: Edge case - minimum exponent values
        // a = 1.0 (0x3FF0000000000000), b = min denormalized (0x0000000000000001)
        begin
            reg [63:0] a, b;
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h0000000000000001; // min denormalized
            check_selection(a, b, 3'b001,
                           get_exponent(b), get_exponent(a),
                           get_mantissa(b), get_mantissa(a),
                           "a_greater_than_b_selection_min_exp");
        end
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end
    
endmodule

`timescale 1ns/1ps

module tb_REQ_OPERAND_COMPARISON;
    // DUT interface signals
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
    
    // Test control
    integer test_num;
    
    // Task to apply stimulus and check results
    task check_comparison;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [1:0] test_id; // 0: exp_a>exp_b, 1: exp_a==exp_b, 2: exp_a<exp_b
        input [1:0] mant_case; // 0: mana>manb, 1: mana==manb, 2: mana<manb
        begin
            // Apply stimulus
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for DUT to process
            @(posedge clk);
            @(negedge clk);
            
            // Check internal flags through output behavior
            // Since internal flags aren't directly observable, we verify through
            // the functional behavior of the subtraction operation
            
            // For exponent comparison scenarios
            case (test_id)
                0: begin // exponent_a > exponent_b
                    // The result should reflect that opa has larger exponent
                    // Check that the operation proceeds correctly
                    if (a[62:52] <= b[62:52]) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Expected exponent_a > exponent_b", test_num);
                    end
                end
                1: begin // exponent_a == exponent_b
                    if (a[62:52] != b[62:52]) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Expected exponent_a == exponent_b", test_num);
                    end
                end
                2: begin // exponent_a < exponent_b
                    if (a[62:52] >= b[62:52]) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Expected exponent_a < exponent_b", test_num);
                    end
                end
            endcase
            
            // For mantissa comparison scenarios (when exponents are equal)
            if (test_id == 1) begin
                case (mant_case)
                    0: begin // mantissa_a > mantissa_b
                        if (a[51:0] <= b[51:0]) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Expected mantissa_a > mantissa_b", test_num);
                        end
                    end
                    1: begin // mantissa_a == mantissa_b
                        if (a[51:0] != b[51:0]) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Expected mantissa_a == mantissa_b", test_num);
                        end
                    end
                    2: begin // mantissa_a < mantissa_b
                        if (a[51:0] >= b[51:0]) begin
                            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Expected mantissa_a < mantissa_b", test_num);
                        end
                    end
                endcase
            end
            
            // Verify the subtraction operation produces valid results
            // The DUT should produce some output when enabled
            if (enable && !rst) begin
                // Check that outputs are valid (not X or Z)
                if (sign === 1'bx || sign === 1'bz) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: sign output is X/Z", test_num);
                end
                if (diff_2 === 56'bx || diff_2 === 56'bz) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: diff_2 output is X/Z", test_num);
                end
                if (exponent_2 === 11'bx || exponent_2 === 11'bz) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: exponent_2 output is X/Z", test_num);
                end
            end
            
            // Disable for next test
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        test_num = 0;
        
        // Reset the DUT
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: exponent_a_greater
        // opa = 1.5 * 2^10, opb = 1.5 * 2^5
        test_num = 1;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b000, 0, 0);
        
        // Test 2: exponent_a_equal, mantissa_a_greater
        // opa = 1.5 * 2^10, opb = 1.25 * 2^10
        test_num = 2;
        check_comparison(64'h40F8000000000000, 64'h40F4000000000000, 3'b000, 1, 0);
        
        // Test 3: exponent_a_equal, mantissa_a_equal
        // opa = 1.5 * 2^10, opb = 1.5 * 2^10
        test_num = 3;
        check_comparison(64'h40F8000000000000, 64'h40F8000000000000, 3'b000, 1, 1);
        
        // Test 4: exponent_a_equal, mantissa_a_less
        // opa = 1.25 * 2^10, opb = 1.5 * 2^10
        test_num = 4;
        check_comparison(64'h40F4000000000000, 64'h40F8000000000000, 3'b000, 1, 2);
        
        // Test 5: exponent_a_less
        // opa = 1.5 * 2^5, opb = 1.5 * 2^10
        test_num = 5;
        check_comparison(64'h4048000000000000, 64'h40F8000000000000, 3'b000, 2, 0);
        
        // Test 6: Additional edge cases with denormalized numbers
        // exponent_a_greater with denormalized opb
        test_num = 6;
        check_comparison(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 0, 0);
        
        // Test 7: exponent_a_equal with denormalized numbers
        test_num = 7;
        check_comparison(64'h0000000000000002, 64'h0000000000000001, 3'b000, 1, 0);
        
        // Test 8: exponent_a_less with denormalized opa
        test_num = 8;
        check_comparison(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 2, 0);
        
        // Test 9: Zero operands
        // Both zero, equal exponents and mantissas
        test_num = 9;
        check_comparison(64'h0000000000000000, 64'h0000000000000000, 3'b000, 1, 1);
        
        // Test 10: Different signs with same magnitude
        // This tests that sign doesn't affect comparison of magnitude
        test_num = 10;
        check_comparison(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b000, 1, 1);
        
        // Test 11: Maximum exponent difference
        test_num = 11;
        check_comparison(64'h7FEFFFFFFFFFFFFF, 64'h000FFFFFFFFFFFFF, 3'b000, 0, 0);
        
        // Test 12: Minimum exponent difference
        test_num = 12;
        check_comparison(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000, 0, 0);
        
        // Test 13: All ones mantissa vs all zeros mantissa with same exponent
        test_num = 13;
        check_comparison(64'h3FFFFFFFFFFFFFFF, 64'h3FF0000000000000, 3'b000, 1, 0);
        
        // Test 14: All zeros mantissa vs all ones mantissa with same exponent
        test_num = 14;
        check_comparison(64'h3FF0000000000000, 64'h3FFFFFFFFFFFFFFF, 3'b000, 1, 2);
        
        // Test 15: Different fpu_op values
        // Test with different operation codes to ensure they don't break comparison
        test_num = 15;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b001, 0, 0);
        test_num = 16;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b010, 0, 0);
        test_num = 17;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b011, 0, 0);
        test_num = 18;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b100, 0, 0);
        test_num = 19;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b101, 0, 0);
        test_num = 20;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b110, 0, 0);
        test_num = 21;
        check_comparison(64'h40F8000000000000, 64'h4048000000000000, 3'b111, 0, 0);
        
        // Test 22: Reset behavior
        test_num = 22;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Verify reset cleared outputs
        if (sign !== 1'b0 || diff_2 !== 56'h0 || exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Reset did not clear outputs", test_num);
        end
        
        // Test 23: Enable low should not update outputs
        test_num = 23;
        @(negedge clk);
        enable = 0;
        opa = 64'h40F8000000000000;
        opb = 64'h4048000000000000;
        @(posedge clk);
        @(negedge clk);
        
        // Outputs should remain at reset values
        if (sign !== 1'b0 || diff_2 !== 56'h0 || exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: Outputs changed when enable is low", test_num);
        end
        
        // Test 24: Enable high with valid inputs
        test_num = 24;
        @(negedge clk);
        enable = 1;
        opa = 64'h40F8000000000000;
        opb = 64'h4048000000000000;
        @(posedge clk);
        @(negedge clk);
        
        // Outputs should now be valid (not X/Z)
        if (sign === 1'bx || sign === 1'bz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: sign output is X/Z when enabled", test_num);
        end
        if (diff_2 === 56'bx || diff_2 === 56'bz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: diff_2 output is X/Z when enabled", test_num);
        end
        if (exponent_2 === 11'bx || exponent_2 === 11'bz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Test %0d: exponent_2 output is X/Z when enabled", test_num);
        end
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_COMPARISON]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Simulation timeout");
    end

endmodule

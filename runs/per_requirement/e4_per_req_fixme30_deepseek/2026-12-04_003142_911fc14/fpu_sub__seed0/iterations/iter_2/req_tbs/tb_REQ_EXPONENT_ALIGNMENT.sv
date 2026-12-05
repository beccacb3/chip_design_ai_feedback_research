module tb_REQ_EXPONENT_ALIGNMENT;
    // DUT interface signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa, opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // Testbench control
    integer test_count = 0;
    integer i;
    reg [10:0] prev_exponent;
    reg [10:0] stable_exponent;
    integer stable_count;
    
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
    
    // Task to apply stimulus and wait for stable output
    task apply_stimulus;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        begin
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait for output to stabilize (check across multiple cycles)
            stable_count = 0;
            prev_exponent = 11'b0;
            stable_exponent = 11'b0;
            
            // Wait up to 50 cycles for stabilization
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk);
                #1; // Sample after clock edge
                if (exponent_2 === prev_exponent) begin
                    stable_count = stable_count + 1;
                    if (stable_count >= 3) begin
                        stable_exponent = exponent_2;
                        break;
                    end
                end else begin
                    stable_count = 0;
                    prev_exponent = exponent_2;
                end
            end
            
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Task to check exponent alignment
    task check_exponent;
        input [63:0] a;
        input [63:0] b;
        input [10:0] expected_exp;
        input string scenario;
        begin
            // Sample outputs after settling
            #1;
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected exponent_2=%0d, got %0d", 
                       scenario, expected_exp, exponent_2);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign_bit, exp, mant};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: Normal exponent difference
        // opa = 1.5 * 2^10, opb = 1.25 * 2^5
        // Expected exponent difference = 5
        begin
            opa = make_double(0, 11'd10, 52'h8000000000000); // 1.5 * 2^10
            opb = make_double(0, 11'd5, 52'h4000000000000);  // 1.25 * 2^5
            apply_stimulus(opa, opb, 3'b001);
            // After alignment, exponent should be 10 (larger exponent)
            check_exponent(opa, opb, 11'd10, "normal_exponent_difference");
        end
        
        // Test 2: Large norm, small denorm difference
        // opa = 1.0 * 2^10 (normalized), opb = denormalized (exponent=0, mantissa=0x0000000000001)
        // Expected: exponent_diff adjusted for denorm case
        begin
            opa = make_double(0, 11'd10, 52'h0000000000000); // 1.0 * 2^10
            opb = make_double(0, 11'd0, 52'h0000000000001);  // denormalized
            apply_stimulus(opa, opb, 3'b001);
            // For denorm, effective exponent is 1, so diff = 10 - 1 = 9
            check_exponent(opa, opb, 11'd10, "large_norm_small_denorm_difference");
        end
        
        // Test 3: Equal exponents
        // opa = 1.5 * 2^7, opb = 1.25 * 2^7
        // Expected exponent difference = 0
        begin
            opa = make_double(0, 11'd7, 52'h8000000000000); // 1.5 * 2^7
            opb = make_double(0, 11'd7, 52'h4000000000000); // 1.25 * 2^7
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd7, "equal_exponents");
        end
        
        // Test 4: Large exponent difference (max)
        // opa = 1.0 * 2^2046, opb = 1.0 * 2^0
        begin
            opa = make_double(0, 11'd2046, 52'h0000000000000);
            opb = make_double(0, 11'd0, 52'h0000000000000);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd2046, "max_exponent_difference");
        end
        
        // Test 5: Both denormalized
        // opa = denorm, opb = denorm
        begin
            opa = make_double(0, 11'd0, 52'h0000000000002);
            opb = make_double(0, 11'd0, 52'h0000000000001);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd0, "both_denormalized");
        end
        
        // Test 6: Negative exponent difference (opa smaller)
        // opa = 1.0 * 2^3, opb = 1.0 * 2^10
        begin
            opa = make_double(0, 11'd3, 52'h0000000000000);
            opb = make_double(0, 11'd10, 52'h0000000000000);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd10, "negative_exponent_difference");
        end
        
        // Test 7: Zero operands
        begin
            opa = 64'h0;
            opb = 64'h0;
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd0, "zero_operands");
        end
        
        // Test 8: One zero, one normal
        begin
            opa = make_double(0, 11'd5, 52'h0000000000000);
            opb = 64'h0;
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd5, "zero_and_normal");
        end
        
        // Test 9: Infinity and normal
        begin
            opa = make_double(0, 11'd2047, 52'h0000000000000); // infinity
            opb = make_double(0, 11'd5, 52'h0000000000000);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd2047, "infinity_and_normal");
        end
        
        // Test 10: NaN and normal
        begin
            opa = make_double(0, 11'd2047, 52'h8000000000000); // NaN
            opb = make_double(0, 11'd5, 52'h0000000000000);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd2047, "nan_and_normal");
        end
        
        // Test 11: Different signs (subtraction becomes addition)
        begin
            opa = make_double(0, 11'd8, 52'h8000000000000);
            opb = make_double(1, 11'd3, 52'h4000000000000);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd8, "different_signs");
        end
        
        // Test 12: Same sign subtraction
        begin
            opa = make_double(0, 11'd12, 52'h8000000000000);
            opb = make_double(0, 11'd12, 52'h4000000000000);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd12, "same_sign_equal_exp");
        end
        
        // Test 13: Denorm with exponent 0 and normal with exponent 1
        begin
            opa = make_double(0, 11'd1, 52'h0000000000000);
            opb = make_double(0, 11'd0, 52'h0000000000001);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd1, "denorm_adjacent_exponent");
        end
        
        // Test 14: Large denorm mantissa
        begin
            opa = make_double(0, 11'd20, 52'h0000000000000);
            opb = make_double(0, 11'd0, 52'hFFFFFFFFFFFFF);
            apply_stimulus(opa, opb, 3'b001);
            check_exponent(opa, opb, 11'd20, "large_denorm_mantissa");
        end
        
        // Test 15: Reset behavior
        begin
            @(negedge clk);
            rst = 1;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] reset: Expected exponent_2=0, got %0d", exponent_2);
            end
            test_count = test_count + 1;
        end
        
        // All tests passed
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $display("Total checks passed: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Testbench timeout");
    end

endmodule

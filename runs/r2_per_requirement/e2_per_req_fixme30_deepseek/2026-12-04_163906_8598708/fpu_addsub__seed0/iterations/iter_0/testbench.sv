`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;
    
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
    
    // Test control
    integer errors;
    
    // Task to check reset state
    task check_reset_state;
        input [63:0] expected_out;
        input expected_ready;
        input string scenario;
        begin
            #1; // Small delay to settle
            if (out !== expected_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - out mismatch: expected %h, got %h", scenario, expected_out, out); end
            end
            if (ready !== expected_ready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - ready mismatch: expected %b, got %b", scenario, expected_ready, ready); end
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1;
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h4000000000000000; // 2.0
            @(posedge clk);
            #1;
            rst = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        
        // Wait for initial reset
        #10;
        
        // Scenario 1: reset_asserted
        $display("Testing reset_asserted scenario...");
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Check reset state after clock edge
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_asserted");
        
        // Hold reset for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_asserted_multiple_cycles");
        
        // Scenario 2: reset_with_enable
        $display("Testing reset_with_enable scenario...");
        rst = 1;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_with_enable");
        
        // Hold reset with enable for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_with_enable_multiple_cycles");
        
        // Scenario 3: reset_without_enable
        $display("Testing reset_without_enable scenario...");
        rst = 1;
        enable = 0;
        fpu_op = 1;
        rmode = 2'b11;
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'hFFF0000000000000; // -Infinity
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_without_enable");
        
        // Hold reset without enable for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_without_enable_multiple_cycles");
        
        // Test reset deassertion and normal operation
        $display("Testing reset deassertion...");
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait for operation to complete
        wait (ready === 1'b1);
        #1;
        
        // Check that operation completed correctly (1.0 + 2.0 = 3.0)
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] post_reset_operation - expected 3.0, got %h", out); end
        end
        
        // Test reset during operation
        $display("Testing reset during operation...");
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait a few cycles then assert reset
        repeat (2) @(posedge clk);
        rst = 1;
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_during_operation");
        
        // Deassert reset and verify clean state
        rst = 0;
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "post_reset_clean_state");
        
        // Test reset with different input values
        $display("Testing reset with various inputs...");
        rst = 1;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b10;
        opa = 64'h8000000000000000; // -0.0
        opb = 64'h7FF0000000000000; // +Infinity
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_various_inputs");
        
        // Final reset check
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "final_reset_check");
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (rst === 1'b1) begin
            // During reset, output should be zero
            if (out !== 64'h0000000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] output not zero during reset"); end
            end
            if (ready !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] ready not zero during reset"); end
            end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;
    // DUT signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    int test_count = 0;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to send stimulus and wait for ready
    task send_operation(input logic op, input logic [1:0] rm, 
                       input logic [63:0] a, input logic [63:0] b);
        @(negedge clk);
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        @(posedge clk);
        #1;
        enable = 0;
        
        // Wait for ready signal
        wait(ready == 1);
        #1;
    endtask
    
    // Task to check operand decomposition via output behavior
    // Since we can't directly observe internal signals, we verify
    // through the functional behavior of the module
    task check_operation(input logic op, input logic [1:0] rm,
                        input logic [63:0] a, input logic [63:0] b,
                        input logic [63:0] expected_out);
        logic [63:0] actual_out;
        actual_out = out;
        if (actual_out !== expected_out) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Operation mismatch: op=%0d rmode=%0d opa=%h opb=%h expected=%h got=%h", 
                   op, rm, a, b, expected_out, actual_out); end
        end
        test_count++;
    endtask
    
    // Helper function to create double-precision values
    function logic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Test scenarios
    initial begin
        logic [63:0] zero_a, zero_b, subnormal_a, subnormal_b;
        logic [63:0] normal_a, normal_b, max_exp_a, max_exp_b;
        logic [63:0] equal_exp_a, equal_exp_b, diff_exp_a, diff_exp_b;
        
        // Initialize test values
        zero_a = 64'h0;                    // +0.0
        zero_b = 64'h8000000000000000;     // -0.0
        subnormal_a = 64'h0000000000000001; // Smallest subnormal
        subnormal_b = 64'h000FFFFFFFFFFFFF; // Largest subnormal
        normal_a = 64'h3FF0000000000000;   // 1.0
        normal_b = 64'h4000000000000000;   // 2.0
        max_exp_a = 64'h7FEFFFFFFFFFFFFF;  // Max normal
        max_exp_b = 64'h7FF0000000000000;  // Infinity
        equal_exp_a = 64'h3FF8000000000000; // 1.5
        equal_exp_b = 64'h3FF4000000000000; // 1.25
        diff_exp_a = 64'h3FF0000000000000;  // 1.0
        diff_exp_b = 64'h4008000000000000;  // 3.0
        
        // Apply reset
        apply_reset();
        
        // Test 1: Addition mode with equal exponents
        send_operation(0, 2'b00, equal_exp_a, equal_exp_b);
        check_operation(0, 2'b00, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        // Test 2: Subtraction mode with equal exponents
        send_operation(1, 2'b00, equal_exp_a, equal_exp_b);
        check_operation(1, 2'b00, equal_exp_a, equal_exp_b, 64'h3FD0000000000000); // 0.25
        
        // Test 3: Addition with different exponents
        send_operation(0, 2'b00, diff_exp_a, diff_exp_b);
        check_operation(0, 2'b00, diff_exp_a, diff_exp_b, 64'h4010000000000000); // 4.0
        
        // Test 4: Subtraction with different exponents
        send_operation(1, 2'b00, diff_exp_b, diff_exp_a);
        check_operation(1, 2'b00, diff_exp_b, diff_exp_a, 64'h4000000000000000); // 2.0
        
        // Test 5: Zero exponent A (subnormal)
        send_operation(0, 2'b00, subnormal_a, normal_a);
        check_operation(0, 2'b00, subnormal_a, normal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 6: Zero exponent B (subnormal)
        send_operation(0, 2'b00, normal_a, subnormal_a);
        check_operation(0, 2'b00, normal_a, subnormal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 7: Max exponent A
        send_operation(0, 2'b00, max_exp_a, normal_a);
        check_operation(0, 2'b00, max_exp_a, normal_a, 64'h7FEFFFFFFFFFFFFF); // Saturated
        
        // Test 8: Max exponent B
        send_operation(0, 2'b00, normal_a, max_exp_a);
        check_operation(0, 2'b00, normal_a, max_exp_a, 64'h7FEFFFFFFFFFFFFF); // Saturated
        
        // Test 9: OPA zero
        send_operation(0, 2'b00, zero_a, normal_a);
        check_operation(0, 2'b00, zero_a, normal_a, 64'h3FF0000000000000); // 1.0
        
        // Test 10: OPA subnormal
        send_operation(0, 2'b00, subnormal_b, normal_a);
        check_operation(0, 2'b00, subnormal_b, normal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 11: OPA normal
        send_operation(0, 2'b00, normal_a, zero_a);
        check_operation(0, 2'b00, normal_a, zero_a, 64'h3FF0000000000000); // 1.0
        
        // Test 12: OPB zero
        send_operation(0, 2'b00, normal_a, zero_b);
        check_operation(0, 2'b00, normal_a, zero_b, 64'h3FF0000000000000); // 1.0
        
        // Test 13: OPB subnormal
        send_operation(0, 2'b00, normal_a, subnormal_b);
        check_operation(0, 2'b00, normal_a, subnormal_b, 64'h3FF0000000000000); // ~1.0
        
        // Test 14: OPB normal
        send_operation(0, 2'b00, zero_a, normal_b);
        check_operation(0, 2'b00, zero_a, normal_b, 64'h4000000000000000); // 2.0
        
        // Test 15: Subtraction with zero result
        send_operation(1, 2'b00, equal_exp_a, equal_exp_a);
        check_operation(1, 2'b00, equal_exp_a, equal_exp_a, 64'h0); // 0.0
        
        // Test 16: Different rounding modes
        send_operation(0, 2'b01, equal_exp_a, equal_exp_b); // Round toward zero
        check_operation(0, 2'b01, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        send_operation(0, 2'b10, equal_exp_a, equal_exp_b); // Round toward +inf
        check_operation(0, 2'b10, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        send_operation(0, 2'b11, equal_exp_a, equal_exp_b); // Round toward -inf
        check_operation(0, 2'b11, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        // Test 17: Subtraction with negative result
        send_operation(1, 2'b00, equal_exp_b, equal_exp_a);
        check_operation(1, 2'b00, equal_exp_b, equal_exp_a, 64'hBFD0000000000000); // -0.25
        
        // Test 18: Addition with negative numbers
        send_operation(0, 2'b00, 64'hBFF0000000000000, 64'hBFF0000000000000); // -1.0 + -1.0
        check_operation(0, 2'b00, 64'hBFF0000000000000, 64'hBFF0000000000000, 64'hC000000000000000); // -2.0
        
        // Test 19: Subtraction with negative numbers
        send_operation(1, 2'b00, 64'hBFF0000000000000, 64'h3FF0000000000000); // -1.0 - 1.0
        check_operation(1, 2'b00, 64'hBFF0000000000000, 64'h3FF0000000000000, 64'hC000000000000000); // -2.0
        
        // Test 20: Infinity handling
        send_operation(0, 2'b00, max_exp_b, normal_a); // inf + 1.0
        check_operation(0, 2'b00, max_exp_b, normal_a, 64'h7FF0000000000000); // inf
        
        // Test 21: NaN handling
        send_operation(0, 2'b00, 64'h7FF8000000000000, normal_a); // NaN + 1.0
        check_operation(0, 2'b00, 64'h7FF8000000000000, normal_a, 64'h7FF8000000000000); // NaN
        
        // Test 22: Zero + Zero
        send_operation(0, 2'b00, zero_a, zero_b);
        check_operation(0, 2'b00, zero_a, zero_b, 64'h0); // +0.0
        
        // Test 23: Subnormal + Subnormal
        send_operation(0, 2'b00, subnormal_a, subnormal_a);
        check_operation(0, 2'b00, subnormal_a, subnormal_a, 64'h0000000000000002); // 2*smallest subnormal
        
        // Test 24: Normal + Subnormal
        send_operation(0, 2'b00, normal_a, subnormal_a);
        check_operation(0, 2'b00, normal_a, subnormal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 25: Max exponent with subtraction
        send_operation(1, 2'b00, max_exp_a, max_exp_a);
        check_operation(1, 2'b00, max_exp_a, max_exp_a, 64'h0); // 0.0
        
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_SPECIAL_CASE_INFINITY =====
module tb_REQ_SPECIAL_CASE_INFINITY;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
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
    
    // Task to apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to send a transaction and wait for ready
    task send_transaction(input logic [63:0] a, b, input logic op, input logic [1:0] rm);
        begin
            // Wait for ready to be low before starting new transaction
            wait(!ready);
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            enable = 1;
            @(posedge clk);
            #1;
            enable = 0;
            // Wait for ready
            wait(ready);
            @(negedge clk);
            #1;
        end
    endtask
    
    // Helper function to check if a value is infinity
    function automatic logic is_infinity(input logic [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    endfunction
    
    // Helper function to check if a value is NaN
    function automatic logic is_nan(input logic [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    endfunction
    
    // Helper function to get sign of infinity
    function automatic logic get_inf_sign(input logic [63:0] val);
        return val[63];
    endfunction
    
    // Task to check infinity result
    task check_infinity_result(input logic [63:0] expected_out, input string test_name);
        begin
            if (!is_infinity(out)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected infinity, got %h", test_name, out); end
            end
            if (out[63] != expected_out[63]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Sign mismatch. Expected %b, got %b", test_name, expected_out[63], out[63]); end
            end
            if (out[62:52] != 11'h7FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Exponent mismatch. Expected 7FF, got %h", test_name, out[62:52]); end
            end
            if (out[51:0] != 52'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Mantissa mismatch. Expected 0, got %h", test_name, out[51:0]); end
            end
            test_count++;
        end
    endtask
    
    // Task to check NaN result
    task check_nan_result(input string test_name);
        begin
            if (!is_nan(out)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN, got %h", test_name, out); end
            end
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: opa_infinity - opa is +infinity, opb is normal number
        $display("Test 1: opa_infinity - opa is +infinity");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "opa_infinity");
        
        // Test 2: opa_infinity - opa is -infinity
        $display("Test 2: opa_infinity - opa is -infinity");
        send_transaction(64'hFFF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "opa_infinity_negative");
        
        // Test 3: opb_infinity - opb is +infinity
        $display("Test 3: opb_infinity - opb is +infinity");
        send_transaction(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "opb_infinity");
        
        // Test 4: opb_infinity - opb is -infinity
        $display("Test 4: opb_infinity - opb is -infinity");
        send_transaction(64'h3FF0000000000000, 64'hFFF0000000000000, 0, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "opb_infinity_negative");
        
        // Test 5: both_infinity - both operands are +infinity
        $display("Test 5: both_infinity - both operands are +infinity");
        send_transaction(64'h7FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "both_infinity_positive");
        
        // Test 6: both_infinity - both operands are -infinity
        $display("Test 6: both_infinity - both operands are -infinity");
        send_transaction(64'hFFF0000000000000, 64'hFFF0000000000000, 0, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "both_infinity_negative");
        
        // Test 7: both_infinity - +infinity + -infinity should be NaN
        $display("Test 7: both_infinity - +infinity + -infinity");
        send_transaction(64'h7FF0000000000000, 64'hFFF0000000000000, 0, 2'b00);
        check_nan_result("infinity_plus_negative_infinity");
        
        // Test 8: infinity_result_ready - check ready signal timing
        $display("Test 8: infinity_result_ready - check ready signal");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: ready not asserted after operation"); end
        end
        test_count++;
        
        // Test 9: opa_nan_encoding - opa is NaN
        $display("Test 9: opa_nan_encoding - opa is NaN");
        send_transaction(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_nan_result("opa_nan");
        
        // Test 10: opa_nan_encoding - opa is signaling NaN
        $display("Test 10: opa_nan_encoding - opa is signaling NaN");
        send_transaction(64'h7FF0000000000001, 64'h3FF0000000000000, 0, 2'b00);
        check_nan_result("opa_signaling_nan");
        
        // Test 11: opb_nan_encoding - opb is NaN
        $display("Test 11: opb_nan_encoding - opb is NaN");
        send_transaction(64'h3FF0000000000000, 64'h7FF8000000000000, 0, 2'b00);
        check_nan_result("opb_nan");
        
        // Test 12: opb_nan_encoding - opb is signaling NaN
        $display("Test 12: opb_nan_encoding - opb is signaling NaN");
        send_transaction(64'h3FF0000000000000, 64'h7FF0000000000001, 0, 2'b00);
        check_nan_result("opb_signaling_nan");
        
        // Test 13: infinity with subtraction operation
        $display("Test 13: infinity with subtraction operation");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_subtraction");
        
        // Test 14: infinity with different rounding modes
        $display("Test 14: infinity with different rounding modes");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b01);
        check_infinity_result(64'h7FF0000000000000, "infinity_round_zero");
        
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b10);
        check_infinity_result(64'h7FF0000000000000, "infinity_round_posinf");
        
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b11);
        check_infinity_result(64'h7FF0000000000000, "infinity_round_neginf");
        
        // Test 15: infinity with negative normal number
        $display("Test 15: infinity with negative normal number");
        send_transaction(64'h7FF0000000000000, 64'hBFF0000000000000, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_plus_negative");
        
        // Test 16: infinity with zero
        $display("Test 16: infinity with zero");
        send_transaction(64'h7FF0000000000000, 64'h0, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_plus_zero");
        
        // Test 17: infinity with subnormal number
        $display("Test 17: infinity with subnormal number");
        send_transaction(64'h7FF0000000000000, 64'h0000000000000001, 0, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_plus_subnormal");
        
        // Test 18: infinity with infinity in different signs
        $display("Test 18: infinity with infinity in different signs");
        send_transaction(64'h7FF0000000000000, 64'hFFF0000000000000, 1, 2'b00);
        check_infinity_result(64'h7FF0000000000000, "infinity_minus_negative_infinity");
        
        send_transaction(64'hFFF0000000000000, 64'h7FF0000000000000, 1, 2'b00);
        check_infinity_result(64'hFFF0000000000000, "negative_infinity_minus_infinity");
        
        // Test 19: NaN with infinity
        $display("Test 19: NaN with infinity");
        send_transaction(64'h7FF8000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_nan_result("nan_plus_infinity");
        
        send_transaction(64'h7FF0000000000000, 64'h7FF8000000000000, 0, 2'b00);
        check_nan_result("infinity_plus_nan");
        
        // Test 20: Verify ready goes low after new transaction starts
        $display("Test 20: ready goes low after new transaction");
        send_transaction(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        @(negedge clk);
        enable = 1;
        @(posedge clk);
        #1;
        if (ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] ready should be low during processing"); end
        end
        enable = 0;
        wait(ready);
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_ALIGNMENT =====
module tb_REQ_OPERAND_ALIGNMENT;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk = 0;
    logic rst = 0;
    logic enable = 0;
    logic fpu_op = 0;
    logic [1:0] rmode = 2'b00;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
    // Clock generation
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
    
    // Helper function to create double-precision floating point
    function [63:0] make_double;
        input sign;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign, exponent, mantissa};
        end
    endfunction
    
    // Task to apply stimulus and wait for result
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            enable = 1;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            // Wait for ready
            wait(ready === 1);
            @(negedge clk);
        end
    endtask
    
    // Test 1: alignment_shift - different exponents, need alignment
    task test_alignment_shift;
        begin
            $display("Test: alignment_shift");
            // 1.5 (0x3FF8000000000000) + 0.75 (0x3FE8000000000000)
            // Exponents differ by 1, smaller mantissa needs shift
            apply_and_wait(64'h3FF8000000000000, 64'h3FE8000000000000, 0, 2'b00);
            // Expected: 2.25 (0x4002000000000000)
            if (out !== 64'h4002000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] alignment_shift: expected 0x4002000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Test 2: no_alignment_shift - equal exponents
    task test_no_alignment_shift;
        begin
            $display("Test: no_alignment_shift");
            // 1.5 (0x3FF8000000000000) + 1.5 (0x3FF8000000000000)
            // Equal exponents, no shift needed
            apply_and_wait(64'h3FF8000000000000, 64'h3FF8000000000000, 0, 2'b00);
            // Expected: 3.0 (0x4008000000000000)
            if (out !== 64'h4008000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_alignment_shift: expected 0x4008000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Test 3: bits_shifted_out - large exponent difference
    task test_bits_shifted_out;
        begin
            $display("Test: bits_shifted_out");
            // 1.0 (0x3FF0000000000000) + 1.0e-10 (0x3DDB7CDFD9D7BDBB)
            // Large exponent difference, many bits shifted out
            apply_and_wait(64'h3FF0000000000000, 64'h3DDB7CDFD9D7BDBB, 0, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000) - small operand effectively zero
            if (out !== 64'h3FF0000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] bits_shifted_out: expected 0x3FF0000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Test 4: no_bits_shifted_out - small exponent difference
    task test_no_bits_shifted_out;
        begin
            $display("Test: no_bits_shifted_out");
            // 1.5 (0x3FF8000000000000) + 1.25 (0x3FF4000000000000)
            // Small exponent difference, no bits lost
            apply_and_wait(64'h3FF8000000000000, 64'h3FF4000000000000, 0, 2'b00);
            // Expected: 2.75 (0x4006000000000000)
            if (out !== 64'h4006000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: expected 0x4006000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Test 5: small_operand_zero_exponent - one operand has zero exponent
    task test_small_operand_zero_exponent;
        begin
            $display("Test: small_operand_zero_exponent");
            // 1.0 (0x3FF0000000000000) + 0.0 (0x0000000000000000)
            // Zero exponent operand, no alignment needed
            apply_and_wait(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000)
            if (out !== 64'h3FF0000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent: expected 0x3FF0000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Test 6: small_operand_nonzero_exponent - both operands have nonzero exponents
    task test_small_operand_nonzero_exponent;
        begin
            $display("Test: small_operand_nonzero_exponent");
            // 2.0 (0x4000000000000000) + 1.0 (0x3FF0000000000000)
            // Both nonzero exponents, need alignment
            apply_and_wait(64'h4000000000000000, 64'h3FF0000000000000, 0, 2'b00);
            // Expected: 3.0 (0x4008000000000000)
            if (out !== 64'h4008000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent: expected 0x4008000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Additional edge case: subtraction with alignment
    task test_subtraction_alignment;
        begin
            $display("Test: subtraction_alignment");
            // 2.0 (0x4000000000000000) - 1.0 (0x3FF0000000000000)
            apply_and_wait(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000)
            if (out !== 64'h3FF0000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] subtraction_alignment: expected 0x3FF0000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Additional edge case: large exponent difference with subtraction
    task test_large_diff_subtraction;
        begin
            $display("Test: large_diff_subtraction");
            // 1.0 (0x3FF0000000000000) - 1.0e-10 (0x3DDB7CDFD9D7BDBB)
            apply_and_wait(64'h3FF0000000000000, 64'h3DDB7CDFD9D7BDBB, 1, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000)
            if (out !== 64'h3FF0000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] large_diff_subtraction: expected 0x3FF0000000000000, got 0x%h", out); end
            end
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 0;
        rmode = 2'b00;
        
        // Reset sequence
        repeat (2) @(negedge clk);
        rst = 0;
        repeat (2) @(negedge clk);
        
        // Run all tests
        test_alignment_shift();
        test_no_alignment_shift();
        test_bits_shifted_out();
        test_no_bits_shifted_out();
        test_small_operand_zero_exponent();
        test_small_operand_nonzero_exponent();
        test_subtraction_alignment();
        test_large_diff_subtraction();
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ADDITION_SUBTRACTION =====
module tb_REQ_ADDITION_SUBTRACTION;
    reg __req_done = 1'b0;
    // DUT interface signals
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
    
    // Testbench helper variables
    logic [63:0] expected_out;
    logic expected_ready;
    int test_count;
    
    // Task to apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to send a transaction and wait for ready
    task send_transaction(input logic op, input logic [1:0] rm, 
                         input logic [63:0] a, input logic [63:0] b,
                         input logic [63:0] exp_out);
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        @(posedge clk);
        #1;
        enable = 0;
        
        // Wait for ready
        wait(ready === 1);
        #1;
        
        // Check output
        if (out !== exp_out) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Output mismatch: expected %h, got %h", exp_out, out); end
        end
        
        // Wait for ready to deassert
        @(posedge clk);
        #1;
    endtask
    
    // Helper function to create double-precision floating point
    function logic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Test addition operation
    task test_addition_operation();
        logic [63:0] a, b, expected;
        
        // Test 1: Simple addition 1.0 + 2.0 = 3.0
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        expected = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        send_transaction(0, 2'b00, a, b, expected);
        
        // Test 2: Addition with different exponents
        a = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        b = make_double(0, 11'h401, 52'h0000000000000); // 4.0
        expected = make_double(0, 11'h401, 52'h2000000000000); // 4.5
        send_transaction(0, 2'b00, a, b, expected);
        
        $display("addition_operation test passed");
    endtask
    
    // Test subtraction operation
    task test_subtraction_operation();
        logic [63:0] a, b, expected;
        
        // Test 1: Simple subtraction 3.0 - 1.0 = 2.0
        a = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        send_transaction(1, 2'b00, a, b, expected);
        
        // Test 2: Subtraction with different exponents
        a = make_double(0, 11'h401, 52'h2000000000000); // 4.5
        b = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        expected = make_double(0, 11'h400, 52'h0000000000000); // 4.0
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("subtraction_operation test passed");
    endtask
    
    // Test sum overflow
    task test_sum_overflow();
        logic [63:0] a, b, expected;
        
        // Test: 1.5 + 1.5 = 3.0 (mantissa overflow)
        a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
        b = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
        expected = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        send_transaction(0, 2'b00, a, b, expected);
        
        $display("sum_overflow test passed");
    endtask
    
    // Test no sum overflow
    task test_no_sum_overflow();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 + 1.0 = 2.0 (no mantissa overflow)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        send_transaction(0, 2'b00, a, b, expected);
        
        $display("no_sum_overflow test passed");
    endtask
    
    // Test diff shift greater than exponent
    task test_diff_shift_gt_exponent();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 - 0.5 = 0.5 (exponent diff = 1)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        expected = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("diff_shift_gt_exponent test passed");
    endtask
    
    // Test diff shift equal to 55
    task test_diff_shift_et_55();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 - very small number (exponent diff = 55)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3C8, 52'h0000000000000); // 2^-55
        expected = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0 (b is too small)
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("diff_shift_et_55 test passed");
    endtask
    
    // Test a magnitude >= b
    task test_a_magnitude_ge_b();
        logic [63:0] a, b, expected;
        
        // Test: 2.0 - 1.0 = 1.0 (a > b)
        a = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        send_transaction(1, 2'b00, a, b, expected);
        
        // Test: 1.0 - 1.0 = 0.0 (a == b)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = 64'h0; // 0.0
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("a_magnitude_ge_b test passed");
    endtask
    
    // Test b magnitude > a
    task test_b_magnitude_gt_a();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 - 2.0 = -1.0 (b > a)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        expected = make_double(1, 11'h3FF, 52'h0000000000000); // -1.0
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("b_magnitude_gt_a test passed");
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Apply reset
        apply_reset();
        
        // Run all tests
        test_addition_operation();
        test_count++;
        
        test_subtraction_operation();
        test_count++;
        
        test_sum_overflow();
        test_count++;
        
        test_no_sum_overflow();
        test_count++;
        
        test_diff_shift_gt_exponent();
        test_count++;
        
        test_diff_shift_et_55();
        test_count++;
        
        test_a_magnitude_ge_b();
        test_count++;
        
        test_b_magnitude_gt_a();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ROUNDING_MODES =====
module tb_REQ_ROUNDING_MODES;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk, rst, enable, fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Test control
    int test_count = 0;
    
    // Task to apply stimulus and wait for result
    task automatic apply_and_wait(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic op,
        input logic [1:0] rm
    );
        @(negedge clk);
        enable <= 1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        rmode <= rm;
        @(posedge clk);
        // Wait for ready
        wait(ready === 1);
        @(negedge clk);
        enable <= 0;
    endtask
    
    // Helper function to create double-precision values
    function automatic logic [63:0] make_double(
        input logic sign,
        input logic [10:0] exponent,
        input logic [51:0] mantissa
    );
        make_double = {sign, exponent, mantissa};
    endfunction
    
    // Helper function to extract sign
    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction
    
    // Helper function to extract exponent
    function automatic logic [10:0] get_exp(input logic [63:0] val);
        return val[62:52];
    endfunction
    
    // Helper function to extract mantissa
    function automatic logic [51:0] get_man(input logic [63:0] val);
        return val[51:0];
    endfunction
    
    // Check rounding for addition with positive operands
    task automatic check_rounding_add(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [1:0] rm,
        input logic [63:0] expected
    );
        logic [63:0] result;
        apply_and_wait(a, b, 0, rm);
        result = out;
        if (result !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Addition rounding mode %0d: got %h, expected %h", rm, result, expected); end
        end
        test_count++;
    endtask
    
    // Check rounding for subtraction with positive operands
    task automatic check_rounding_sub(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [1:0] rm,
        input logic [63:0] expected
    );
        logic [63:0] result;
        apply_and_wait(a, b, 1, rm);
        result = out;
        if (result !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Subtraction rounding mode %0d: got %h, expected %h", rm, result, expected); end
        end
        test_count++;
    endtask
    
    // Test round-to-nearest-even
    task automatic test_round_nearest_even();
        // 1.0 + 2^-53 (exactly halfway between 1.0 and 1.0+2^-52)
        // Should round to even (1.0)
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b00,
            64'h3FF0000000000000   // 1.0 (round to even)
        );
        
        // 1.0 + 2^-52 + 2^-53 (just above halfway)
        // Should round up to 1.0+2^-52
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CB0000000000000,  // 2^-52 + 2^-53
            2'b00,
            64'h3FF0000000000001   // 1.0 + 2^-52
        );
        
        // 1.0 + 2^-52 (exactly representable)
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-52
            2'b00,
            64'h3FF0000000000001   // 1.0 + 2^-52
        );
        
        // 1.5 + 2^-53 (halfway between 1.5 and 1.5+2^-52)
        // Should round to even (1.5+2^-52)
        check_rounding_add(
            64'h3FF8000000000000,  // 1.5
            64'h3CA0000000000000,  // 2^-53
            2'b00,
            64'h3FF8000000000001   // 1.5 + 2^-52
        );
    endtask
    
    // Test round-toward-zero
    task automatic test_round_toward_zero();
        // 1.0 + 2^-53 (positive, should truncate)
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b01,
            64'h3FF0000000000000   // 1.0 (truncated)
        );
        
        // 1.0 + 2^-52 + 2^-53 (positive, should truncate)
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CB0000000000000,  // 2^-52 + 2^-53
            2'b01,
            64'h3FF0000000000001   // 1.0 + 2^-52 (truncated)
        );
        
        // Subtraction: 1.0 - 2^-53 (positive result, should truncate)
        check_rounding_sub(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b01,
            64'h3FEFFFFFFFFFFFFF   // 1.0 - 2^-52 (truncated)
        );
    endtask
    
    // Test round-toward-positive-infinity
    task automatic test_round_posinf();
        // 1.0 + 2^-53 (positive, should round up)
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b10,
            64'h3FF0000000000001   // 1.0 + 2^-52 (rounded up)
        );
        
        // 1.0 - 2^-53 (positive result, should round up)
        check_rounding_sub(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b10,
            64'h3FF0000000000000   // 1.0 (rounded up)
        );
        
        // Negative result: -1.0 + 2^-53 (should round toward zero)
        check_rounding_add(
            64'hBFF0000000000000,  // -1.0
            64'h3CA0000000000000,  // 2^-53
            2'b10,
            64'hBFEFFFFFFFFFFFFF   // -1.0 + 2^-52 (toward zero)
        );
    endtask
    
    // Test round-toward-negative-infinity
    task automatic test_round_neginf();
        // 1.0 + 2^-53 (positive, should truncate)
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b11,
            64'h3FF0000000000000   // 1.0 (truncated)
        );
        
        // 1.0 - 2^-53 (positive result, should truncate)
        check_rounding_sub(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b11,
            64'h3FEFFFFFFFFFFFFF   // 1.0 - 2^-52 (truncated)
        );
        
        // Negative result: -1.0 + 2^-53 (should round toward -inf)
        check_rounding_add(
            64'hBFF0000000000000,  // -1.0
            64'h3CA0000000000000,  // 2^-53
            2'b11,
            64'hBFF0000000000001   // -1.0 - 2^-52 (toward -inf)
        );
    endtask
    
    // Test rounding triggers with exact halfway cases
    task automatic test_rounding_triggers();
        // Test round_nearest_trigger: exact halfway
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53 (exact halfway)
            2'b00,
            64'h3FF0000000000000   // Round to even
        );
        
        // Test round_posinf_trigger: positive result with remainder
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3C90000000000000,  // 2^-54 (less than halfway)
            2'b10,
            64'h3FF0000000000001   // Round up
        );
        
        // Test round_neginf_trigger: negative result with remainder
        check_rounding_add(
            64'hBFF0000000000000,  // -1.0
            64'h3C90000000000000,  // 2^-54
            2'b11,
            64'hBFF0000000000001   // Round toward -inf
        );
    endtask
    
    // Test rounding enabled/disabled scenarios
    task automatic test_rounding_enabled_disabled();
        // Rounding enabled: exact result should be same for all modes
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            2'b00,
            64'h4000000000000000   // 2.0
        );
        
        // Rounding disabled (exact result): all modes should give same result
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            2'b01,
            64'h3FF8000000000000   // 1.5
        );
        
        // Rounding enabled with subtraction
        check_rounding_sub(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000000,  // 2^-53
            2'b00,
            64'h3FEFFFFFFFFFFFFF   // 1.0 - 2^-52 (round to even)
        );
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Reset sequence
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Run all rounding mode tests
        test_round_nearest_even();
        test_round_toward_zero();
        test_round_posinf();
        test_round_neginf();
        test_rounding_triggers();
        test_rounding_enabled_disabled();
        
        // All tests passed
        $display("PASS: [REQ_ROUNDING_MODES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;
    // DUT signals
    logic clk, rst, enable, fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Helper function to create double-precision bit patterns
    function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Helper function to extract exponent from double
    function [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction
    
    // Helper function to extract mantissa from double
    function [51:0] get_mant(input [63:0] val);
        get_mant = val[51:0];
    endfunction
    
    // Helper function to extract sign from double
    function logic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction
    
    // Task to apply stimulus and wait for result
    task apply_and_wait(input logic op, input logic [1:0] rm, input [63:0] a, input [63:0] b);
        begin
            @(negedge clk);
            enable = 1;
            fpu_op = op;
            rmode = rm;
            opa = a;
            opb = b;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            // Wait for ready
            wait(ready == 1);
            @(negedge clk);
        end
    endtask
    
    // Task to check result
    task check_result(input [63:0] expected, input string test_name);
        begin
            if (out !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", test_name, expected, out); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: sum_round_overflow - Addition with mantissa overflow requiring exponent adjustment
        // 1.5 + 1.5 = 3.0 (mantissa overflow from 1.5 to 3.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "sum_round_overflow");
        end
        
        // Test 2: no_sum_round_overflow - Addition without mantissa overflow
        // 1.0 + 0.5 = 1.5
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "no_sum_round_overflow");
        end
        
        // Test 3: diff_round_overflow - Subtraction with rounding overflow
        // 1.0 - 0.5 = 0.5 (no overflow, but test with rounding)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "diff_round_overflow");
        end
        
        // Test 4: no_diff_round_overflow - Subtraction without rounding overflow
        // 1.5 - 0.5 = 1.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "no_diff_round_overflow");
        end
        
        // Test 5: addition_result - Basic addition with normalization
        // 2.0 + 3.0 = 5.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            expected = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "addition_result");
        end
        
        // Test 6: subtraction_result - Basic subtraction with normalization
        // 5.0 - 2.0 = 3.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            b = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "subtraction_result");
        end
        
        // Test 7: Edge case - Large exponent difference requiring significant alignment
        // 1.0 + 2^-52 (smallest denormal) = 1.0 (rounds to 1.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd0, 52'h0000000000001); // 2^-52
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "large_exponent_diff");
        end
        
        // Test 8: Negative result normalization
        // -1.5 + 0.5 = -1.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(1, 11'd1023, 52'h8000000000000); // -1.5
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "negative_result");
        end
        
        // Test 9: Rounding mode effects on normalization
        // 1.0 + 2^-53 (half ULP) with round-to-nearest-even
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd0, 52'h0000000000000); // 2^-53 (denormal)
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "round_nearest_even");
        end
        
        // Test 10: Round towards zero with overflow
        // 1.5 + 1.5 = 3.0 (round towards zero)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b11, a, b);
            check_result(expected, "round_towards_zero");
        end
        
        // Test 11: Round towards positive infinity
        // 1.0 + 2^-53 (just below half ULP) with round-up
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd0, 52'h0000000000000); // 2^-53
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b10, a, b);
            check_result(expected, "round_pos_inf");
        end
        
        // Test 12: Round towards negative infinity
        // -1.0 - 2^-53 with round-down
        begin
            logic [63:0] a, b, expected;
            a = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            b = make_double(0, 11'd0, 52'h0000000000000); // 2^-53
            expected = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            apply_and_wait(1, 2'b11, a, b);
            check_result(expected, "round_neg_inf");
        end
        
        // Test 13: Exponent adjustment for very large numbers
        // 1.7976931348623157e308 + 1.7976931348623157e308 = Infinity (overflow)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd2046, 52'hFFFFFFFFFFFFF); // Max finite
            b = make_double(0, 11'd2046, 52'hFFFFFFFFFFFFF); // Max finite
            expected = make_double(0, 11'd2047, 52'h0000000000000); // Infinity
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exponent_overflow");
        end
        
        // Test 14: Exponent adjustment for very small numbers
        // 2^-1022 + 2^-1022 = 2^-1021
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            b = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            expected = make_double(0, 11'd2, 52'h0000000000000); // 2^-1021
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exponent_underflow");
        end
        
        // Test 15: Normalization after subtraction with cancellation
        // 1.0 - 0.9999999999999999 = 1.11e-16
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
            expected = make_double(0, 11'd970, 52'h0000000000000); // ~1.11e-16
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "cancellation_normalization");
        end
        
        // Test 16: Multiple pipeline operations
        begin
            logic [63:0] a, b, expected;
            // First operation
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "pipeline_op1");
            
            // Second operation immediately after
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            expected = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "pipeline_op2");
        end
        
        // Test 17: Reset behavior
        begin
            @(negedge clk);
            rst = 1;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Reset did not clear ready"); end
            end
            test_count = test_count + 1;
        end
        
        // Test 18: Enable gating
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            
            // Don't enable
            @(negedge clk);
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = a;
            opb = b;
            @(posedge clk);
            @(negedge clk);
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Ready asserted without enable"); end
            end
            test_count = test_count + 1;
            
            // Now enable and check
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "enable_gating");
        end
        
        // Test 19: Different rounding modes with same operands
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd0, 52'h0000000000000); // 2^-53
            
            // Round to nearest even
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "rmode_rne");
            
            // Round towards zero
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b11, a, b);
            check_result(expected, "rmode_rtz");
            
            // Round towards positive infinity
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b10, a, b);
            check_result(expected, "rmode_rpi");
            
            // Round towards negative infinity
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b01, a, b);
            check_result(expected, "rmode_rni");
        end
        
        // Test 20: Sign handling in subtraction
        // 1.0 - (-1.0) = 2.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            expected = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "sign_subtraction");
        end
        
        // Test 21: Zero result normalization
        // 1.0 - 1.0 = 0.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            expected = 64'h0; // +0.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "zero_result");
        end
        
        // Test 22: Negative zero handling
        // -0.0 + 0.0 = 0.0 (round to nearest even)
        begin
            logic [63:0] a, b, expected;
            a = 64'h8000000000000000; // -0.0
            b = 64'h0; // +0.0
            expected = 64'h0; // +0.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "negative_zero");
        end
        
        // Test 23: Large mantissa alignment
        // 1.0 + 2^-50 (requires 50-bit alignment)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd973, 52'h0000000000000); // 2^-50
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "large_alignment");
        end
        
        // Test 24: Exponent difference exactly 52 (mantissa boundary)
        // 1.0 + 2^-52 = 1.0 (rounds to 1.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd971, 52'h0000000000000); // 2^-52
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exp_diff_52");
        end
        
        // Test 25: Exponent difference 53 (beyond mantissa)
        // 1.0 + 2^-53 = 1.0 (rounds to 1.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd970, 52'h0000000000000); // 2^-53
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exp_diff_53");
        end
        
        // Test 26: Both operands equal with different signs
        // 1.0 + (-1.0) = 0.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            expected = 64'h0; // +0.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "equal_opposite_signs");
        end
        
        // Test 27: Subnormal result normalization
        // 2^-1022 - 2^-1022 = 0.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            b = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            expected = 64'h0; // +0.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "subnormal_result");
        end
        
        // Test 28: Multiple consecutive operations with different modes
        begin
            logic [63:0] a, b, expected;
            
            // Addition with round to nearest
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "consecutive_op1");
            
            // Subtraction with round towards zero
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 0.5
            apply_and_wait(1, 2'b11, a, b);
            check_result(expected, "consecutive_op2");
            
            // Addition with round towards positive infinity
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            apply_and_wait(0, 2'b10, a, b);
            check_result(expected, "consecutive_op3");
        end
        
        // Test 29: Exponent adjustment with rounding overflow
        // 1.9999999999999998 + 0.0000000000000002 = 2.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'hFFFFFFFFFFFFF); // ~1.9999999999999998
            b = make_double(0, 11'd970, 52'h0000000000000); // ~2.22e-16
            expected = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "rounding_overflow_exp");
        end
        
        // Test 30: Final comprehensive test
        begin
            logic [63:0] a, b, expected;
            // Complex operation with normalization
            a = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            b = make_double(1, 11'd1024, 52'h8000000000000); // -3.0
            expected = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "comprehensive_test");
        end
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count;
    
    // Clock period
    localparam TIME_CLK = 10;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #(TIME_CLK/2) clk = ~clk;
    end
    
    // Task: Reset DUT
    task reset_dut();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task: Apply operation and wait for ready
    task apply_op(input logic [63:0] a, input logic [63:0] b, 
                  input logic op, input logic [1:0] rm);
        opa = a;
        opb = b;
        fpu_op = op;
        rmode = rm;
        enable = 1;
        // Wait for ready to be asserted
        wait(ready == 1);
        #1; // Sample after ready
    endtask
    
    // Task: Check output
    task check_output(input logic [63:0] expected, input string test_name);
        if (out !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected %h, got %h", 
                   test_name, expected, out); end
        end
    endtask
    
    // Task: Check ready signal
    task check_ready(input logic expected, input string test_name);
        if (ready !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected ready=%b, got %b", 
                   test_name, expected, ready); end
        end
    endtask
    
    // Test 1: output_ready - Normal operation produces ready output
    task test_output_ready();
        logic [63:0] expected;
        // 1.0 + 1.0 = 2.0
        expected = 64'h4000000000000000;
        apply_op(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_ready(1, "output_ready");
        check_output(expected, "output_ready");
        #(TIME_CLK);
    endtask
    
    // Test 2: output_not_ready - Before enable, ready should be low
    task test_output_not_ready();
        enable = 0;
        #(TIME_CLK);
        check_ready(0, "output_not_ready");
        #(TIME_CLK);
    endtask
    
    // Test 3: infinity_output - Infinity input produces infinity output
    task test_infinity_output();
        logic [63:0] expected;
        // +inf + 1.0 = +inf
        expected = 64'h7FF0000000000000;
        apply_op(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_ready(1, "infinity_output");
        check_output(expected, "infinity_output");
        #(TIME_CLK);
        
        // -inf + 1.0 = -inf
        expected = 64'hFFF0000000000000;
        apply_op(64'hFFF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_ready(1, "infinity_output");
        check_output(expected, "infinity_output");
        #(TIME_CLK);
        
        // 1.0 + +inf = +inf
        expected = 64'h7FF0000000000000;
        apply_op(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_ready(1, "infinity_output");
        check_output(expected, "infinity_output");
        #(TIME_CLK);
    endtask
    
    // Test 4: normal_output - Normal numbers produce correct results
    task test_normal_output();
        logic [63:0] expected;
        
        // 1.0 + 2.0 = 3.0
        expected = 64'h4008000000000000;
        apply_op(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
        
        // 1.0 - 0.5 = 0.5
        expected = 64'h3FE0000000000000;
        apply_op(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
        
        // 0.5 + 0.25 = 0.75
        expected = 64'h3FE8000000000000;
        apply_op(64'h3FE0000000000000, 64'h3FD0000000000000, 0, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
        
        // 1.0 + 0.0 = 1.0
        expected = 64'h3FF0000000000000;
        apply_op(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        reset_dut();
        
        // Test output_not_ready first (after reset)
        test_output_not_ready();
        test_count++;
        
        // Test normal output
        test_normal_output();
        test_count++;
        
        // Test infinity output
        test_infinity_output();
        test_count++;
        
        // Test output_ready
        test_output_ready();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PIPELINE_CONTROL =====
module tb_REQ_PIPELINE_CONTROL;
    reg __req_done = 1'b0;
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;
    
    // Testbench control
    integer test_count;
    integer errors;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1;
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h3FF0000000000000; // 1.0
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to check ready deasserted after reset
    task check_ready_deasserted;
        begin
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be deasserted after reset"); end
            end
        end
    endtask
    
    // Task to check pipeline advance with enable
    task check_pipeline_advance;
        begin
            // Assert enable
            enable = 1;
            @(posedge clk);
            #1;
            // Check ready is not yet asserted (pipeline still processing)
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted too early after enable"); end
            end
            // Deassert enable after first cycle
            enable = 0;
        end
    endtask
    
    // Task to check pipeline completion
    task check_pipeline_complete;
        begin
            integer wait_cycles;
            // Wait for ready to be asserted (pipeline completion)
            wait_cycles = 0;
            while (ready !== 1 && wait_cycles < 100) begin
                @(posedge clk);
                #1;
                wait_cycles = wait_cycles + 1;
            end
            if (ready !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not asserted within expected pipeline latency"); end
            end
        end
    endtask
    
    // Task to check pipeline near complete (ready asserted at expected time)
    task check_pipeline_near_complete;
        begin
            integer cycle_count;
            // Count cycles from enable assertion to ready assertion
            cycle_count = 0;
            enable = 1;
            @(posedge clk);
            #1;
            while (ready !== 1 && cycle_count < 100) begin
                @(posedge clk);
                #1;
                cycle_count = cycle_count + 1;
            end
            enable = 0;
            if (ready !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline did not complete"); end
            end
            // Check ready remains asserted for at least one cycle
            @(posedge clk);
            #1;
            if (ready !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready deasserted too early"); end
            end
        end
    endtask
    
    // Task to check ready asserted
    task check_ready_asserted;
        begin
            if (ready !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be asserted"); end
            end
        end
    endtask
    
    // Task to check ready deasserted
    task check_ready_deasserted_after_complete;
        begin
            // After pipeline completes, ready should eventually deassert
            // when new operation starts or after some cycles
            @(posedge clk);
            #1;
            // Note: ready may stay asserted until next enable, so we check
            // that it's not asserted when enable is low and pipeline is idle
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be deasserted when idle"); end
            end
        end
    endtask
    
    // Task to check pipeline disabled
    task check_pipeline_disabled;
        begin
            // When enable is deasserted, pipeline should not advance
            enable = 0;
            @(posedge clk);
            #1;
            // Check ready is not asserted (pipeline not processing)
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted when pipeline disabled"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        errors = 0;
        
        // Apply reset
        apply_reset();
        check_ready_deasserted();
        test_count = test_count + 1;
        
        // Test pipeline advance
        check_pipeline_advance();
        test_count = test_count + 1;
        
        // Test pipeline complete
        check_pipeline_complete();
        test_count = test_count + 1;
        
        // Test pipeline near complete
        check_pipeline_near_complete();
        test_count = test_count + 1;
        
        // Test ready asserted
        check_ready_asserted();
        test_count = test_count + 1;
        
        // Test ready deasserted
        check_ready_deasserted_after_complete();
        test_count = test_count + 1;
        
        // Test pipeline disabled
        check_pipeline_disabled();
        test_count = test_count + 1;
        
        // Additional test: pipeline advance with multiple enables
        begin
            integer i;
            // Reset again
            apply_reset();
            // Enable for multiple cycles
            enable = 1;
            for (i = 0; i < 3; i = i + 1) begin
                @(posedge clk);
                #1;
                if (ready !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted prematurely during multi-cycle enable"); end
                end
            end
            enable = 0;
            // Wait for completion
            while (ready !== 1) begin
                @(posedge clk);
                #1;
            end
            test_count = test_count + 1;
        end
        
        // Test pipeline disabled during operation
        begin
            // Reset again
            apply_reset();
            // Start operation
            enable = 1;
            @(posedge clk);
            #1;
            // Disable before completion
            enable = 0;
            // Check ready not asserted
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted after enable deasserted"); end
            end
            test_count = test_count + 1;
        end
        
        // Test ready deasserted after new operation starts
        begin
            // Reset again
            apply_reset();
            // Complete first operation
            enable = 1;
            while (ready !== 1) begin
                @(posedge clk);
                #1;
            end
            enable = 0;
            // Start new operation
            enable = 1;
            @(posedge clk);
            #1;
            // Ready should be deasserted for new operation
            if (ready !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not deasserted for new operation"); end
            end
            enable = 0;
            test_count = test_count + 1;
        end
        
        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_addsub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_SPECIAL_CASE_INFINITY u_REQ_SPECIAL_CASE_INFINITY();
    tb_REQ_OPERAND_ALIGNMENT u_REQ_OPERAND_ALIGNMENT();
    tb_REQ_ADDITION_SUBTRACTION u_REQ_ADDITION_SUBTRACTION();
    tb_REQ_ROUNDING_MODES u_REQ_ROUNDING_MODES();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_PIPELINE_CONTROL u_REQ_PIPELINE_CONTROL();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_SPECIAL_CASE_INFINITY.__req_done && u_REQ_OPERAND_ALIGNMENT.__req_done && u_REQ_ADDITION_SUBTRACTION.__req_done && u_REQ_ROUNDING_MODES.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_PIPELINE_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

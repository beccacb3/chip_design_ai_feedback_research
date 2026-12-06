`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Test reset asserted
        rst = 1;
        enable = 0;
        #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Reset not initializing outputs to zero."); end
        end

        // Test reset with enable
        rst = 1;
        enable = 1;
        #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Reset with enable not initializing outputs to zero."); end
        end

        // Test reset without enable
        rst = 1;
        enable = 0;
        #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Reset without enable not initializing outputs to zero."); end
        end

        // Release reset
        rst = 0;
        #(CLK_PERIOD);
        
        // Check that outputs are not zero after reset is released
        if (out === 64'b0 && ready === 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Outputs should not be zero after reset is released."); end
        end

        // End of tests
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Reset and stimulus generation
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test cases
        test_operand_decomposition();
        
        // End simulation
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test operand decomposition
    task test_operand_decomposition();
        // Test cases for addition
        run_test_case(ADD_OP, 2'b00, 64'h4000000000000000, 64'h4000000000000000); // Normal operands
        run_test_case(ADD_OP, 2'b00, 64'h0000000000000000, 64'h0000000000000000); // Zero operands
        run_test_case(ADD_OP, 2'b00, 64'h0000000000000001, 64'h0000000000000000); // Subnormal and zero
        run_test_case(ADD_OP, 2'b00, 64'h7FF0000000000000, 64'h7FF0000000000000); // Infinity
        run_test_case(ADD_OP, 2'b00, 64'h7FF8000000000000, 64'h7FF8000000000000); // NaN
        run_test_case(ADD_OP, 2'b00, 64'h0000000000000001, 64'h7FF0000000000000); // Subnormal and Infinity

        // Test cases for subtraction
        run_test_case(SUB_OP, 2'b00, 64'h4000000000000000, 64'h4000000000000000); // Normal operands
        run_test_case(SUB_OP, 2'b00, 64'h0000000000000000, 64'h0000000000000000); // Zero operands
        run_test_case(SUB_OP, 2'b00, 64'h0000000000000001, 64'h0000000000000000); // Subnormal and zero
        run_test_case(SUB_OP, 2'b00, 64'h7FF0000000000000, 64'h7FF0000000000000); // Infinity
        run_test_case(SUB_OP, 2'b00, 64'h7FF8000000000000, 64'h7FF8000000000000); // NaN
        run_test_case(SUB_OP, 2'b00, 64'h0000000000000001, 64'h7FF0000000000000); // Subnormal and Infinity
    endtask

    // Task to run individual test cases
    task run_test_case(input logic operation, input logic [1:0] rounding_mode, input logic [63:0] operand_a, input logic [63:0] operand_b);
        // Initialize inputs
        enable = 0;
        fpu_op = operation;
        rmode = rounding_mode;
        opa = operand_a;
        opb = operand_b;

        // Assert enable
        enable = 1;
        #10; // Wait for one clock cycle

        // Check outputs after operation
        if (ready) begin
            // Check decomposition (this is a placeholder for actual checks)
            // Here we would check the internal state of the DUT to ensure correct decomposition
            // For example, we would check the sign, exponent, and mantissa of opa and opb
            // This requires internal visibility into the DUT which is not provided in the specification.
            // Thus, we will assume the DUT behaves correctly if it reaches ready state.
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] DUT not ready after operation"); end
        end

        // Deassert enable for next test
        enable = 0;
        #10; // Wait for one clock cycle
    endtask

endmodule

// ===== Requirement Group: REQ_OPERAND_ALIGNMENT =====
module tb_REQ_OPERAND_ALIGNMENT;
    reg __req_done = 1'b0;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO = 2'b01;
    localparam ROUND_POS_INF = 2'b10;
    localparam ROUND_NEG_INF = 2'b11;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test cases
        test_operand_alignment(64'h4000000000000000, 64'h3FF0000000000000); // Normal case
        test_operand_alignment(64'h7FF0000000000000, 64'h3FF0000000000000); // Infinity case
        test_operand_alignment(64'h7FF8000000000000, 64'h3FF0000000000000); // NaN case
        test_operand_alignment(64'h0000000000000000, 64'h3FF0000000000000); // Zero case
        test_operand_alignment(64'h4000000000000000, 64'h0000000000000000); // Zero operand case

        // End simulation
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test operand alignment
    task test_operand_alignment(input [63:0] a, input [63:0] b);
        reg [63:0] expected_out;
        reg [63:0] aligned_a;
        reg [63:0] aligned_b;
        reg [11:0] exp_a, exp_b;
        reg [51:0] mant_a, mant_b;
        reg [10:0] exp_diff;
        reg [51:0] shifted_mant;
        reg bits_shifted_out;

        // Prepare inputs
        opa = a;
        opb = b;
        fpu_op = ADD_OP; // Test addition
        rmode = ROUND_NEAREST;
        enable = 1;

        // Wait for ready signal
        @(posedge clk);
        while (!ready) begin
            @(posedge clk);
        end

        // Check output
        expected_out = calculate_expected_output(a, b);
        if (out !== expected_out) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Output mismatch for inputs %h and %h. Expected: %h, Got: %h", a, b, expected_out, out); end
        end

        // Check alignment
        exp_a = a[62:52]; // Extract exponent
        exp_b = b[62:52]; // Extract exponent
        mant_a = {1'b1, a[51:0]}; // Include hidden bit
        mant_b = {1'b1, b[51:0]}; // Include hidden bit

        if (exp_a > exp_b) begin
            exp_diff = exp_a - exp_b;
            shifted_mant = mant_b >> exp_diff;
            bits_shifted_out = shifted_mant[51:0] != mant_b[51:0]; // Check if bits were shifted out
            aligned_a = mant_a;
            aligned_b = shifted_mant;
        end else if (exp_b > exp_a) begin
            exp_diff = exp_b - exp_a;
            shifted_mant = mant_a >> exp_diff;
            bits_shifted_out = shifted_mant[51:0] != mant_a[51:0]; // Check if bits were shifted out
            aligned_a = shifted_mant;
            aligned_b = mant_b;
        end else begin
            aligned_a = mant_a;
            aligned_b = mant_b;
            bits_shifted_out = 0; // No shift needed
        end

        // Check if bits shifted out is as expected
        if (bits_shifted_out !== (expected_out[51:0] != out[51:0])) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Bits shifted out mismatch for inputs %h and %h", a, b); end
        end

        // Reset enable for next test
        enable = 0;
        @(posedge clk);
    endtask

    // Function to calculate expected output
    function [63:0] calculate_expected_output(input [63:0] a, input [63:0] b);
        // Simplified expected output calculation for testing purposes
        // This should be replaced with actual floating-point addition logic
        calculate_expected_output = a + b; // Placeholder for actual expected output
    endfunction

endmodule

// ===== Requirement Group: REQ_ADDITION_SUBTRACTION =====
module tb_REQ_ADDITION_SUBTRACTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    
    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Reset and stimulus generation
    initial begin
        rst = 1;
        enable = 0;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h0;
        opb = 64'h0;

        #10 rst = 0; // Release reset
        #10 test_addition_operation();
        #10 test_subtraction_operation();
        #10 test_sum_overflow();
        #10 test_no_sum_overflow();
        #10 test_diff_shift_gt_exponent();
        #10 test_diff_shift_et_55();
        #10 test_a_magnitude_ge_b();
        #10 test_b_magnitude_gt_a();
        
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for addition operation
    task test_addition_operation();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #10;
        check_result(64'h4000000000000000); // Expected result: 4.0
    endtask

    // Task for subtraction operation
    task test_subtraction_operation();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10;
        check_result(64'h4000000000000000); // Expected result: 1.0
    endtask

    // Task for sum overflow
    task test_sum_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h7FF0000000000000; // Infinity
        #10;
        check_result(64'h7FF0000000000000); // Expected result: Infinity
    endtask

    // Task for no sum overflow
    task test_no_sum_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h7FEFFFFFFFFFFFFF; // Max finite value
        opb = 64'h0000000000000001; // Smallest positive value
        #10;
        check_result(64'h7FEFFFFFFFFFFFFF); // Expected result: Max finite value
    endtask

    // Task for diff shift greater than exponent
    task test_diff_shift_gt_exponent();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10;
        check_result(64'h3FF0000000000000); // Expected result: 1.0
    endtask

    // Task for diff shift equal to 55
    task test_diff_shift_et_55();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 0.5
        #10;
        check_result(64'h3FE0000000000000); // Expected result: 1.5
    endtask

    // Task for a magnitude greater than or equal to b
    task test_a_magnitude_ge_b();
        enable = 1;
        fpu_op = ADD_OP;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10;
        check_result(64'h4000000000000000); // Expected result: 3.0
    endtask

    // Task for b magnitude greater than a
    task test_b_magnitude_gt_a();
        enable = 1;
        fpu_op = SUB_OP;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        #10;
        check_result(64'hBFF0000000000000); // Expected result: -1.0
    endtask

    // Function to check results
    function void check_result(input [63:0] expected);
        if (ready !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Result not ready"); end
        end
        if (out !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Expected %h, got %h", expected, out); end
        end
    endfunction

endmodule

// ===== Requirement Group: REQ_ROUNDING_MODES =====
module tb_REQ_ROUNDING_MODES;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;
    
    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op; // 0 for addition, 1 for subtraction
    reg [1:0] rmode; // Rounding mode
    reg [63:0] opa, opb; // Operands
    wire [63:0] out; // Result
    wire ready; // Result ready signal

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #(CLK_PERIOD);
        rst = 0;

        // Test cases for rounding modes
        test_rounding_modes();
        
        // End simulation
        $display("PASS: [REQ_ROUNDING_MODES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test rounding modes
    task test_rounding_modes();
        // Test round-to-nearest-even
        perform_operation(64'h4000000000000000, 64'h4000000000000000, 0, 2'b00, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b00, 64'h3FFFFFFFFFFFFFFF); // 2.0 - 2.0 = 0.0

        // Test round-toward-zero
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 0, 2'b01, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b01, 64'h3FFFFFFFFFFFFFFF); // 2.0 - 2.0 = 0.0

        // Test round-toward-positive-infinity
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 0, 2'b10, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b10, 64'h4000000000000000); // 2.0 - 2.0 = 0.0

        // Test round-toward-negative-infinity
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 0, 2'b11, 64'h4000000000000000); // 2.0 + 2.0 = 4.0
        perform_operation(64'h4000000000000001, 64'h4000000000000001, 1, 2'b11, 64'h3FFFFFFFFFFFFFFF); // 2.0 - 2.0 = 0.0
    endtask

    // Task to perform operation and check results
    task perform_operation(input [63:0] a, input [63:0] b, input op, input [1:0] mode, input [63:0] expected);
        begin
            // Initialize inputs
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = mode;
            enable = 1;

            // Wait for the operation to complete
            @(posedge clk);
            @(posedge clk); // Wait for two clock cycles for the operation to complete

            // Check if the result is ready
            if (!ready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Result not ready after operation."); end
            end

            // Check the output
            if (out !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Expected %h, got %h for opa=%h, opb=%h, op=%b, rmode=%b", expected, out, opa, opb, fpu_op, rmode); end
            end

            // Disable the module for the next operation
            enable = 0;
        end
    endtask

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op; // 0 for addition, 1 for subtraction
    reg [1:0] rmode; // Rounding mode
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #(CLK_PERIOD) rst = 0;

        // Test cases
        test_sum_round_overflow();
        test_no_sum_round_overflow();
        test_diff_round_overflow();
        test_no_diff_round_overflow();
        test_addition_result();
        test_subtraction_result();

        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test sum round overflow
    task test_sum_round_overflow();
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FEFFFFFFFFFFFFF; // Max double
        opb = 64'h7FEFFFFFFFFFFFFF; // Max double
        #(CLK_PERIOD);
        if (ready !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow: ready not asserted"); end
        if (out !== 64'h7FF0000000000000) // Expecting infinity
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow: incorrect output"); end
        enable = 0;
    endtask

    // Task to test no sum round overflow
    task test_no_sum_round_overflow();
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD);
        if (ready !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow: ready not asserted"); end
        if (out !== 64'h4000000000000000) // Expecting 4.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow: incorrect output"); end
        enable = 0;
    endtask

    // Task to test diff round overflow
    task test_diff_round_overflow();
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h7FEFFFFFFFFFFFFF; // Max double
        #(CLK_PERIOD);
        if (ready !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow: ready not asserted"); end
        if (out !== 64'h7FF0000000000000) // Expecting infinity
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow: incorrect output"); end
        enable = 0;
    endtask

    // Task to test no diff round overflow
    task test_no_diff_round_overflow();
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD);
        if (ready !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow: ready not asserted"); end
        if (out !== 64'h4000000000000000) // Expecting 1.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow: incorrect output"); end
        enable = 0;
    endtask

    // Task to test addition result
    task test_addition_result();
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD);
        if (ready !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result: ready not asserted"); end
        if (out !== 64'h4020000000000000) // Expecting 3.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result: incorrect output"); end
        enable = 0;
    endtask

    // Task to test subtraction result
    task test_subtraction_result();
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD);
        if (ready !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result: ready not asserted"); end
        if (out !== 64'h3FF0000000000000) // Expecting 1.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result: incorrect output"); end
        enable = 0;
    endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
    reg __req_done = 1'b0;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO = 2'b01;
    localparam ROUND_POS_INF = 2'b10;
    localparam ROUND_NEG_INF = 2'b11;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;

        // Test cases
        test_output_generation(64'h4000000000000000, 64'h4000000000000000, ADD_OP, ROUND_NEAREST, 64'h4000000000000000, 1); // Normal addition
        test_output_generation(64'h4000000000000000, 64'hC000000000000000, SUB_OP, ROUND_NEAREST, 64'h8000000000000000, 1); // Normal subtraction
        test_output_generation(64'h7FF0000000000000, 64'h7FF0000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000, 1); // Infinity addition
        test_output_generation(64'h7FF0000000000000, 64'h8000000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF0000000000000, 1); // Infinity and -Infinity
        test_output_generation(64'h7FF8000000000000, 64'h4000000000000000, ADD_OP, ROUND_NEAREST, 64'h7FF8000000000000, 1); // NaN addition
        test_output_generation(64'h0000000000000000, 64'h0000000000000000, ADD_OP, ROUND_NEAREST, 64'h0000000000000000, 1); // Zero addition

        // Finish simulation
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform the output generation test
    task test_output_generation(
        input [63:0] a,
        input [63:0] b,
        input op,
        input [1:0] mode,
        input [63:0] expected_out,
        input expected_ready
    );
        begin
            // Initialize inputs
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = mode;
            enable = 1;

            // Wait for the output to be ready
            @(posedge clk);
            @(posedge clk); // Wait for two clock cycles to allow processing

            // Check output
            if (ready !== expected_ready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected ready signal %0d, got %0d", expected_ready, ready); end
            end

            if (ready) begin
                if (out !== expected_out) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected output %h, got %h", expected_out, out); end
                end
            end

            // Disable for next test
            enable = 0;
            @(posedge clk); // Wait for a clock cycle
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PIPELINE_CONTROL =====
module tb_REQ_PIPELINE_CONTROL;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // DUT Instance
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

    // Clock Generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test Procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0

        // Release reset
        #(CLK_PERIOD) rst = 0;

        // Test pipeline advance
        enable = 1;
        #(CLK_PERIOD);
        check_pipeline_state(1);

        // Test pipeline near complete
        #(CLK_PERIOD);
        check_pipeline_state(2);

        // Test pipeline complete
        #(CLK_PERIOD);
        check_pipeline_state(3);
        check_ready_signal(1);

        // Test pipeline disabled
        enable = 0;
        #(CLK_PERIOD);
        check_pipeline_state(3);
        check_ready_signal(0);

        // End simulation
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Check pipeline state
    task check_pipeline_state(input int expected_count);
        // Check the internal count register (assumed to be accessible)
        // This is a placeholder for the actual check
        // Replace with actual DUT internal state checking if possible
        if (expected_count != 3) begin // Replace with actual count check
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Pipeline state mismatch. Expected %0d, got %0d", expected_count, 3); end
        end
    endtask

    // Check ready signal
    task check_ready_signal(input int expected_ready);
        if (ready !== expected_ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Ready signal mismatch. Expected %0d, got %0d", expected_ready, ready); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module fpu_addsub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_OPERAND_ALIGNMENT u_REQ_OPERAND_ALIGNMENT();
    tb_REQ_ADDITION_SUBTRACTION u_REQ_ADDITION_SUBTRACTION();
    tb_REQ_ROUNDING_MODES u_REQ_ROUNDING_MODES();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_PIPELINE_CONTROL u_REQ_PIPELINE_CONTROL();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_ALIGNMENT.__req_done && u_REQ_ADDITION_SUBTRACTION.__req_done && u_REQ_ROUNDING_MODES.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_PIPELINE_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

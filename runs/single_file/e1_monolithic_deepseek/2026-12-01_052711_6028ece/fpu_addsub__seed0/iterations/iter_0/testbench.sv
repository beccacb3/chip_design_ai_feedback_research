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

// Testbench local variables
int test_count = 0;
int error_count = 0;
logic [63:0] expected_out;
logic expected_ready;

// IEEE 754 constants
localparam [63:0] POS_ZERO = 64'h0000000000000000;
localparam [63:0] NEG_ZERO = 64'h8000000000000000;
localparam [63:0] POS_INF  = 64'h7FF0000000000000;
localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
localparam [63:0] QNAN     = 64'h7FF8000000000000;
localparam [63:0] ONE      = 64'h3FF0000000000000;
localparam [63:0] TWO      = 64'h4000000000000000;
localparam [63:0] HALF     = 64'h3FE0000000000000;
localparam [63:0] MAX_DBL  = 64'h7FEFFFFFFFFFFFFF;
localparam [63:0] MIN_DBL  = 64'h0010000000000000;

// Task to apply stimulus and wait for result
task apply_and_wait(input logic [63:0] a, b, input logic op, input logic [1:0] rm);
    begin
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
    end
endtask

// Task to check result
task check_result(input logic [63:0] expected, input string test_name);
    begin
        if (out !== expected) begin
            $display("FAIL: %s - Expected %h, got %h", test_name, expected, out);
            $fatal(1, "FAIL: %s", test_name);
        end
        test_count++;
    end
endtask

// Task to check special cases
task check_special(input logic [63:0] a, b, input logic op, input logic [1:0] rm, input logic [63:0] expected, input string test_name);
    begin
        apply_and_wait(a, b, op, rm);
        check_result(expected, test_name);
    end
endtask

// Task to check basic operations
task check_basic(input logic [63:0] a, b, input logic op, input logic [1:0] rm, input logic [63:0] expected, input string test_name);
    begin
        apply_and_wait(a, b, op, rm);
        check_result(expected, test_name);
    end
endtask

// Task to check rounding modes
task check_rounding(input logic [63:0] a, b, input logic op, input string test_name);
    begin
        // Round to nearest even
        apply_and_wait(a, b, op, 2'b00);
        check_result(expected_out, {test_name, " - RNE"});
        
        // Round towards zero
        apply_and_wait(a, b, op, 2'b01);
        check_result(expected_out, {test_name, " - RTZ"});
        
        // Round towards positive infinity
        apply_and_wait(a, b, op, 2'b10);
        check_result(expected_out, {test_name, " - RPI"});
        
        // Round towards negative infinity
        apply_and_wait(a, b, op, 2'b11);
        check_result(expected_out, {test_name, " - RNI"});
    end
endtask

// Main test sequence
initial begin
    // Initialize
    rst = 1;
    enable = 0;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h0;
    opb = 64'h0;
    
    // Reset sequence
    repeat(2) @(negedge clk);
    rst = 0;
    repeat(2) @(negedge clk);
    
    // Test 1: Zero + Zero = Zero
    check_special(POS_ZERO, POS_ZERO, 0, 2'b00, POS_ZERO, "Zero + Zero");
    
    // Test 2: Zero - Zero = Zero
    check_special(POS_ZERO, POS_ZERO, 1, 2'b00, POS_ZERO, "Zero - Zero");
    
    // Test 3: Positive + Positive
    check_basic(ONE, TWO, 0, 2'b00, 64'h4008000000000000, "1 + 2 = 3");
    
    // Test 4: Positive - Positive
    check_basic(TWO, ONE, 1, 2'b00, ONE, "2 - 1 = 1");
    
    // Test 5: Negative + Positive
    check_basic(64'hBFF0000000000000, ONE, 0, 2'b00, POS_ZERO, "-1 + 1 = 0");
    
    // Test 6: Infinity + Finite = Infinity
    check_special(POS_INF, ONE, 0, 2'b00, POS_INF, "Inf + 1 = Inf");
    
    // Test 7: Infinity - Infinity = NaN
    check_special(POS_INF, POS_INF, 1, 2'b00, QNAN, "Inf - Inf = NaN");
    
    // Test 8: NaN + Finite = NaN
    check_special(QNAN, ONE, 0, 2'b00, QNAN, "NaN + 1 = NaN");
    
    // Test 9: NaN - NaN = NaN
    check_special(QNAN, QNAN, 1, 2'b00, QNAN, "NaN - NaN = NaN");
    
    // Test 10: Infinity + Infinity = Infinity
    check_special(POS_INF, POS_INF, 0, 2'b00, POS_INF, "Inf + Inf = Inf");
    
    // Test 11: Negative Infinity + Negative Infinity = Negative Infinity
    check_special(NEG_INF, NEG_INF, 0, 2'b00, NEG_INF, "-Inf + -Inf = -Inf");
    
    // Test 12: Infinity + Negative Infinity = NaN
    check_special(POS_INF, NEG_INF, 0, 2'b00, QNAN, "Inf + -Inf = NaN");
    
    // Test 13: Zero + Negative Zero = Zero
    check_special(POS_ZERO, NEG_ZERO, 0, 2'b00, POS_ZERO, "0 + -0 = 0");
    
    // Test 14: Negative Zero + Negative Zero = Negative Zero
    check_special(NEG_ZERO, NEG_ZERO, 0, 2'b00, NEG_ZERO, "-0 + -0 = -0");
    
    // Test 15: Subtraction with different signs
    check_basic(ONE, 64'hBFF0000000000000, 1, 2'b00, TWO, "1 - (-1) = 2");
    
    // Test 16: Large exponent difference
    check_basic(MAX_DBL, MIN_DBL, 0, 2'b00, MAX_DBL, "Max + Min = Max");
    
    // Test 17: Small exponent difference
    check_basic(ONE, 64'h3FF0000000000001, 0, 2'b00, 64'h3FF0000000000001, "1 + 1.0000000000000002 = 2.0000000000000004");
    
    // Test 18: Rounding - round to nearest even
    // 1.5 + 1.5 = 3.0 (exact)
    check_basic(64'h3FF8000000000000, 64'h3FF8000000000000, 0, 2'b00, 64'h4008000000000000, "1.5 + 1.5 = 3.0");
    
    // Test 19: Rounding - round towards zero
    // 1.0 + 0.1 = 1.1 (rounds to 1.0 in RTZ)
    check_basic(ONE, 64'h3FB999999999999A, 0, 2'b01, ONE, "1 + 0.1 = 1.0 (RTZ)");
    
    // Test 20: Rounding - round towards positive infinity
    // 1.0 + 0.1 = 1.1 (rounds to 1.1 in RPI)
    check_basic(ONE, 64'h3FB999999999999A, 0, 2'b10, 64'h3FF199999999999A, "1 + 0.1 = 1.1 (RPI)");
    
    // Test 21: Rounding - round towards negative infinity
    // 1.0 + 0.1 = 1.1 (rounds to 1.0 in RNI)
    check_basic(ONE, 64'h3FB999999999999A, 0, 2'b11, ONE, "1 + 0.1 = 1.0 (RNI)");
    
    // Test 22: Overflow to infinity
    check_special(MAX_DBL, MAX_DBL, 0, 2'b00, POS_INF, "Max + Max = Inf (overflow)");
    
    // Test 23: Underflow to zero
    check_special(MIN_DBL, 64'h8000000000000001, 0, 2'b00, POS_ZERO, "Min + tiny = 0 (underflow)");
    
    // Test 24: Subtraction resulting in zero
    check_basic(ONE, ONE, 1, 2'b00, POS_ZERO, "1 - 1 = 0");
    
    // Test 25: Negative result
    check_basic(ONE, TWO, 1, 2'b00, 64'hBFF0000000000000, "1 - 2 = -1");
    
    // Test 26: Ready signal behavior
    begin
        logic [63:0] temp_out;
        logic temp_ready;
        @(negedge clk);
        enable <= 1;
        opa <= ONE;
        opb <= TWO;
        fpu_op <= 0;
        rmode <= 2'b00;
        @(posedge clk);
        // Check ready is low initially
        if (ready !== 0) begin
            $fatal(1, "FAIL: Ready should be low during processing");
        end
        wait(ready === 1);
        @(negedge clk);
        enable <= 0;
        // Check result
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: Ready test - Expected 3.0, got %h", out);
        end
        test_count++;
    end
    
    // Test 27: Pipeline behavior - multiple operations
    begin
        logic [63:0] results [0:3];
        logic [63:0] expected_results [0:3];
        expected_results[0] = 64'h4008000000000000; // 1+2=3
        expected_results[1] = 64'h4000000000000000; // 2+2=4
        expected_results[2] = 64'h3FF0000000000000; // 1+0=1
        expected_results[3] = 64'h4000000000000000; // 2+2=4
        
        // Issue multiple operations
        @(negedge clk);
        enable <= 1;
        opa <= ONE; opb <= TWO; fpu_op <= 0; rmode <= 2'b00;
        @(posedge clk);
        @(negedge clk);
        opa <= TWO; opb <= TWO; fpu_op <= 0; rmode <= 2'b00;
        @(posedge clk);
        @(negedge clk);
        opa <= ONE; opb <= POS_ZERO; fpu_op <= 0; rmode <= 2'b00;
        @(posedge clk);
        @(negedge clk);
        opa <= TWO; opb <= TWO; fpu_op <= 0; rmode <= 2'b00;
        @(posedge clk);
        
        // Collect results
        for (int i = 0; i < 4; i++) begin
            wait(ready === 1);
            results[i] = out;
            @(negedge clk);
        end
        enable <= 0;
        
        // Check results
        for (int i = 0; i < 4; i++) begin
            if (results[i] !== expected_results[i]) begin
                $fatal(1, "FAIL: Pipeline test %0d - Expected %h, got %h", i, expected_results[i], results[i]);
            end
            test_count++;
        end
    end
    
    // Test 28: Reset behavior
    begin
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        if (ready !== 0) begin
            $fatal(1, "FAIL: Ready should be low after reset");
        end
        test_count++;
    end
    
    // Test 29: Enable gating
    begin
        @(negedge clk);
        enable <= 0;
        opa <= ONE;
        opb <= ONE;
        fpu_op <= 0;
        rmode <= 2'b00;
        repeat(5) @(posedge clk);
        if (ready !== 0) begin
            $fatal(1, "FAIL: Ready should be low when enable is deasserted");
        end
        test_count++;
    end
    
    // Test 30: Subtraction with rounding modes
    begin
        // 1.0 - 0.1 = 0.9
        // RNE: 0.9
        apply_and_wait(ONE, 64'h3FB999999999999A, 1, 2'b00);
        check_result(64'h3FECCCCCCCCCCCCD, "1 - 0.1 = 0.9 (RNE)");
        
        // RTZ: 0.9
        apply_and_wait(ONE, 64'h3FB999999999999A, 1, 2'b01);
        check_result(64'h3FECCCCCCCCCCCCC, "1 - 0.1 = 0.9 (RTZ)");
        
        // RPI: 0.9
        apply_and_wait(ONE, 64'h3FB999999999999A, 1, 2'b10);
        check_result(64'h3FECCCCCCCCCCCCD, "1 - 0.1 = 0.9 (RPI)");
        
        // RNI: 0.9
        apply_and_wait(ONE, 64'h3FB999999999999A, 1, 2'b11);
        check_result(64'h3FECCCCCCCCCCCCC, "1 - 0.1 = 0.9 (RNI)");
    end
    
    // Test 31: Negative infinity operations
    check_special(NEG_INF, ONE, 0, 2'b00, NEG_INF, "-Inf + 1 = -Inf");
    check_special(NEG_INF, ONE, 1, 2'b00, NEG_INF, "-Inf - 1 = -Inf");
    check_special(ONE, NEG_INF, 1, 2'b00, POS_INF, "1 - (-Inf) = Inf");
    
    // Test 32: NaN propagation
    check_special(QNAN, POS_INF, 0, 2'b00, QNAN, "NaN + Inf = NaN");
    check_special(POS_INF, QNAN, 1, 2'b00, QNAN, "Inf - NaN = NaN");
    
    // Test 33: Zero with infinity
    check_special(POS_ZERO, POS_INF, 0, 2'b00, POS_INF, "0 + Inf = Inf");
    check_special(POS_ZERO, NEG_INF, 1, 2'b00, POS_INF, "0 - (-Inf) = Inf");
    
    // Test 34: Large numbers
    check_basic(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00, POS_INF, "Max + Max = Inf");
    check_basic(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 1, 2'b00, POS_ZERO, "Max - Max = 0");
    
    // Test 35: Small numbers
    check_basic(MIN_DBL, MIN_DBL, 0, 2'b00, 64'h0020000000000000, "Min + Min = 2*Min");
    check_basic(MIN_DBL, MIN_DBL, 1, 2'b00, POS_ZERO, "Min - Min = 0");
    
    // Test 36: Different signs with subtraction
    check_basic(64'hBFF0000000000000, 64'hBFF0000000000000, 1, 2'b00, POS_ZERO, "-1 - (-1) = 0");
    check_basic(64'hBFF0000000000000, 64'hBFF0000000000000, 0, 2'b00, 64'hC000000000000000, "-1 + (-1) = -2");
    
    // Test 37: Exponent alignment
    check_basic(64'h3FF0000000000000, 64'h3E00000000000000, 0, 2'b00, 64'h3FF0000000000000, "1 + 2^-9 = 1");
    check_basic(64'h3E00000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h3FF0000000000000, "2^-9 + 1 = 1");
    
    // Test 38: Mantissa alignment
    check_basic(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 0, 2'b00, 64'h3FFFFFFFFFFFFFFF, "1 + 0.9999999999999999 = 1.9999999999999998");
    
    // Test 39: Rounding tie cases
    // 1.5 + 0.5 = 2.0 (exact)
    check_basic(64'h3FF8000000000000, 64'h3FE0000000000000, 0, 2'b00, 64'h4000000000000000, "1.5 + 0.5 = 2.0");
    
    // Test 40: Rounding with carry
    check_basic(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000, "1 + 1 = 2");
    
    // Test 41: Negative zero results
    check_basic(64'h8000000000000000, 64'h8000000000000000, 1, 2'b00, POS_ZERO, "-0 - (-0) = 0");
    check_basic(64'h8000000000000000, POS_ZERO, 0, 2'b00, NEG_ZERO, "-0 + 0 = -0");
    
    // Test 42: Infinity with zero
    check_special(POS_INF, POS_ZERO, 0, 2'b00, POS_INF, "Inf + 0 = Inf");
    check_special(POS_INF, POS_ZERO, 1, 2'b00, POS_INF, "Inf - 0 = Inf");
    
    // Test 43: NaN with zero
    check_special(QNAN, POS_ZERO, 0, 2'b00, QNAN, "NaN + 0 = NaN");
    check_special(QNAN, POS_ZERO, 1, 2'b00, QNAN, "NaN - 0 = NaN");
    
    // Test 44: Large negative numbers
    check_basic(64'hC000000000000000, 64'hC000000000000000, 0, 2'b00, 64'hC010000000000000, "-2 + (-2) = -4");
    check_basic(64'hC000000000000000, 64'hC000000000000000, 1, 2'b00, POS_ZERO, "-2 - (-2) = 0");
    
    // Test 45: Mixed large and small
    check_basic(64'h7FEFFFFFFFFFFFFF, MIN_DBL, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF, "Max + Min = Max");
    check_basic(64'h7FEFFFFFFFFFFFFF, MIN_DBL, 1, 2'b00, 64'h7FEFFFFFFFFFFFFF, "Max - Min = Max");
    
    // Test 46: Rounding modes with negative numbers
    // -1.5 + 0.1 = -1.4
    apply_and_wait(64'hBFF8000000000000, 64'h3FB999999999999A, 0, 2'b00);
    check_result(64'hBFF6666666666666, "-1.5 + 0.1 = -1.4 (RNE)");
    
    apply_and_wait(64'hBFF8000000000000, 64'h3FB999999999999A, 0, 2'b01);
    check_result(64'hBFF6666666666666, "-1.5 + 0.1 = -1.4 (RTZ)");
    
    apply_and_wait(64'hBFF8000000000000, 64'h3FB999999999999A, 0, 2'b10);
    check_result(64'hBFF6666666666666, "-1.5 + 0.1 = -1.4 (RPI)");
    
    apply_and_wait(64'hBFF8000000000000, 64'h3FB999999999999A, 0, 2'b11);
    check_result(64'hBFF6666666666666, "-1.5 + 0.1 = -1.4 (RNI)");
    
    // Test 47: Subtraction with different signs and rounding
    // 1.5 - (-0.1) = 1.6
    apply_and_wait(64'h3FF8000000000000, 64'hBFB999999999999A, 1, 2'b00);
    check_result(64'h3FF999999999999A, "1.5 - (-0.1) = 1.6 (RNE)");
    
    // Test 48: Very large exponent difference
    check_basic(64'h7FEFFFFFFFFFFFFF, 64'h0000000000000001, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF, "Max + tiny = Max");
    
    // Test 49: Very small exponent difference
    check_basic(64'h3FF0000000000000, 64'h3FF0000000000001, 0, 2'b00, 64'h3FF0000000000001, "1 + 1.0000000000000002 = 2.0000000000000004");
    
    // Test 50: All rounding modes for addition
    // 0.1 + 0.2 = 0.3 (approximately)
    apply_and_wait(64'h3FB999999999999A, 64'h3FC999999999999A, 0, 2'b00);
    check_result(64'h3FD3333333333333, "0.1 + 0.2 = 0.3 (RNE)");
    
    apply_and_wait(64'h3FB999999999999A, 64'h3FC999999999999A, 0, 2'b01);
    check_result(64'h3FD3333333333333, "0.1 + 0.2 = 0.3 (RTZ)");
    
    apply_and_wait(64'h3FB999999999999A, 64'h3FC999999999999A, 0, 2'b10);
    check_result(64'h3FD3333333333333, "0.1 + 0.2 = 0.3 (RPI)");
    
    apply_and_wait(64'h3FB999999999999A, 64'h3FC999999999999A, 0, 2'b11);
    check_result(64'h3FD3333333333333, "0.1 + 0.2 = 0.3 (RNI)");
    
    // Test 51: Subtraction with rounding modes
    // 0.3 - 0.1 = 0.2 (approximately)
    apply_and_wait(64'h3FD3333333333333, 64'h3FB999999999999A, 1, 2'b00);
    check_result(64'h3FC999999999999A, "0.3 - 0.1 = 0.2 (RNE)");
    
    // Test 52: Infinity with rounding modes
    check_special(POS_INF, ONE, 0, 2'b00, POS_INF, "Inf + 1 = Inf (RNE)");
    check_special(POS_INF, ONE, 0, 2'b01, POS_INF, "Inf + 1 = Inf (RTZ)");
    check_special(POS_INF, ONE, 0, 2'b10, POS_INF, "Inf + 1 = Inf (RPI)");
    check_special(POS_INF, ONE, 0, 2'b11, POS_INF, "Inf + 1 = Inf (RNI)");
    
    // Test 53: NaN with rounding modes
    check_special(QNAN, ONE, 0, 2'b00, QNAN, "NaN + 1 = NaN (RNE)");
    check_special(QNAN, ONE, 0, 2'b01, QNAN, "NaN + 1 = NaN (RTZ)");
    check_special(QNAN, ONE, 0, 2'b10, QNAN, "NaN + 1 = NaN (RPI)");
    check_special(QNAN, ONE, 0, 2'b11, QNAN, "NaN + 1 = NaN (RNI)");
    
    // Test 54: Zero with rounding modes
    check_special(POS_ZERO, POS_ZERO, 0, 2'b00, POS_ZERO, "0 + 0 = 0 (RNE)");
    check_special(POS_ZERO, POS_ZERO, 0, 2'b01, POS_ZERO, "0 + 0 = 0 (RTZ)");
    check_special(POS_ZERO, POS_ZERO, 0, 2'b10, POS_ZERO, "0 + 0 = 0 (RPI)");
    check_special(POS_ZERO, POS_ZERO, 0, 2'b11, POS_ZERO, "0 + 0 = 0 (RNI)");
    
    // Test 55: Negative zero with rounding modes
    check_special(NEG_ZERO, NEG_ZERO, 0, 2'b00, NEG_ZERO, "-0 + -0 = -0 (RNE)");
    check_special(NEG_ZERO, NEG_ZERO, 0, 2'b01, NEG_ZERO, "-0 + -0 = -0 (RTZ)");
    check_special(NEG_ZERO, NEG_ZERO, 0, 2'b10, NEG_ZERO, "-0 + -0 = -0 (RPI)");
    check_special(NEG_ZERO, NEG_ZERO, 0, 2'b11, NEG_ZERO, "-0 + -0 = -0 (RNI)");
    
    // Test 56: Overflow with rounding modes
    check_special(MAX_DBL, MAX_DBL, 0, 2'b00, POS_INF, "Max + Max = Inf (RNE)");
    check_special(MAX_DBL, MAX_DBL, 0, 2'b01, POS_INF, "Max + Max = Inf (RTZ)");
    check_special(MAX_DBL, MAX_DBL, 0, 2'b10, POS_INF, "Max + Max = Inf (RPI)");
    check_special(MAX_DBL, MAX_DBL, 0, 2'b11, POS_INF, "Max + Max = Inf (RNI)");
    
    // Test 57: Underflow with rounding modes
    check_special(MIN_DBL, 64'h8000000000000001, 0, 2'b00, POS_ZERO, "Min + tiny = 0 (RNE)");
    check_special(MIN_DBL, 64'h8000000000000001, 0, 2'b01, POS_ZERO, "Min + tiny = 0 (RTZ)");
    check_special(MIN_DBL, 64'h8000000000000001, 0, 2'b10, POS_ZERO, "Min + tiny = 0 (RPI)");
    check_special(MIN_DBL, 64'h8000000000000001, 0, 2'b11, POS_ZERO, "Min + tiny = 0 (RNI)");
    
    // Test 58: Subtraction overflow
    check_special(64'h7FEFFFFFFFFFFFFF, 64'h8000000000000001, 1, 2'b00, POS_INF, "Max - (-tiny) = Inf");
    
    // Test 59: Subtraction underflow
    check_special(MIN_DBL, 64'h8000000000000001, 1, 2'b00, POS_ZERO, "Min - (-tiny) = 0");
    
    // Test 60: Final check
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

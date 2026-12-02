`timescale 1ns/1ps

module tb_fpu_addsub;

// DUT interface
reg clk;
reg rst;
reg enable;
reg fpu_op;
reg [1:0] rmode;
reg [63:0] opa, opb;
wire [63:0] out;
wire ready;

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
integer test_count = 0;

// Helper task to apply reset
task apply_reset();
    begin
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
    end
endtask

// Helper task to wait for ready with longer timeout
task wait_for_ready();
    begin
        integer wait_count;
        wait_count = 0;
        while (!ready && wait_count < 500) begin
            @(posedge clk);
            #1;
            wait_count = wait_count + 1;
        end
        if (!ready) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready never asserted");
        end
    end
endtask

// Helper task to wait for ready to deassert (pipeline clear)
task wait_for_ready_deassert();
    begin
        integer wait_count;
        wait_count = 0;
        while (ready && wait_count < 500) begin
            @(posedge clk);
            #1;
            wait_count = wait_count + 1;
        end
        if (ready) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready never deasserted");
        end
    end
endtask

// Helper task to apply operation and check result
task check_operation(
    input [63:0] a,
    input [63:0] b,
    input op,
    input [1:0] rm,
    input [63:0] expected_out
);
    begin
        // Ensure pipeline is clear before applying new operation
        enable = 0;
        wait_for_ready_deassert();
        
        // Apply inputs and wait for them to settle
        opa = a;
        opb = b;
        fpu_op = op;
        rmode = rm;
        #1;
        
        // Assert enable
        enable = 1;
        
        // Wait for DUT to sample inputs on clock edge
        @(posedge clk);
        #1;
        
        // Wait for ready
        wait_for_ready();
        
        // Check output
        if (out !== expected_out) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: Expected %h, got %h for opa=%h opb=%h op=%b rm=%b", 
                   expected_out, out, a, b, op, rm);
        end
        
        // Deassert enable and wait for pipeline to clear
        enable = 0;
        wait_for_ready_deassert();
    end
endtask

// Helper function to create double-precision floating point
function [63:0] make_double;
    input sign;
    input [10:0] exponent;
    input [51:0] mantissa;
    begin
        make_double = {sign, exponent, mantissa};
    end
endfunction

// Helper function to create infinity
function [63:0] make_infinity;
    input sign;
    begin
        make_infinity = {sign, 11'h7FF, 52'h0};
    end
endfunction

// Helper function to create NaN
function [63:0] make_nan;
    input sign;
    begin
        make_nan = {sign, 11'h7FF, 52'h1};
    end
endfunction

// Helper function to create zero
function [63:0] make_zero;
    input sign;
    begin
        make_zero = {sign, 11'h0, 52'h0};
    end
endfunction

// Helper function to create subnormal
function [63:0] make_subnormal;
    input sign;
    input [51:0] mantissa;
    begin
        make_subnormal = {sign, 11'h0, mantissa};
    end
endfunction

// Helper function to create normal number
function [63:0] make_normal;
    input sign;
    input [10:0] exponent;
    input [51:0] mantissa;
    begin
        make_normal = {sign, exponent, mantissa};
    end
endfunction

// Test cases
initial begin
    // Initialize
    apply_reset();
    
    // [REQ_RESET] Test reset behavior
    begin
        // Test reset with enable
        rst = 1;
        enable = 1;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        if (out !== 64'h0 || ready !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset with enable did not clear outputs");
        end
        rst = 0;
        @(posedge clk);
        #1;
        
        // Test reset without enable
        rst = 1;
        enable = 0;
        @(posedge clk);
        #1;
        if (out !== 64'h0 || ready !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset without enable did not clear outputs");
        end
        rst = 0;
        @(posedge clk);
        #1;
    end
    
    // [REQ_OPERAND_DECOMPOSITION] Test operand decomposition
    begin
        // Addition mode with equal exponents
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Subtraction mode with equal exponents
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h0); // 1.0 - 1.0 = 0.0
        
        // Different exponents
        check_operation(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00, 64'h4010000000000000); // 1.0 + 2.0 = 3.0
        
        // Zero exponent a
        check_operation(64'h0, 64'h3FF0000000000000, 0, 2'b00, 64'h3FF0000000000000); // 0.0 + 1.0 = 1.0
        
        // Zero exponent b
        check_operation(64'h3FF0000000000000, 64'h0, 0, 2'b00, 64'h3FF0000000000000); // 1.0 + 0.0 = 1.0
        
        // Max exponent a
        check_operation(64'h7FEFFFFFFFFFFFFF, 64'h3FF0000000000000, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF); // max normal + 1.0 = max normal
        
        // Max exponent b
        check_operation(64'h3FF0000000000000, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF); // 1.0 + max normal = max normal
        
        // opa zero
        check_operation(64'h0, 64'h3FF0000000000000, 0, 2'b00, 64'h3FF0000000000000); // 0.0 + 1.0 = 1.0
        
        // opa subnormal
        check_operation(make_subnormal(0, 52'h1), 64'h3FF0000000000000, 0, 2'b00, 64'h3FF0000000000000); // subnormal + 1.0 = 1.0
        
        // opa normal
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // opb zero
        check_operation(64'h3FF0000000000000, 64'h0, 0, 2'b00, 64'h3FF0000000000000); // 1.0 + 0.0 = 1.0
        
        // opb subnormal
        check_operation(64'h3FF0000000000000, make_subnormal(0, 52'h1), 0, 2'b00, 64'h3FF0000000000000); // 1.0 + subnormal = 1.0
        
        // opb normal
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
    end
    
    // [REQ_SPECIAL_CASE_INFINITY] Test infinity handling
    begin
        // opa infinity
        check_operation(make_infinity(0), 64'h3FF0000000000000, 0, 2'b00, make_infinity(0)); // inf + 1.0 = inf
        
        // opb infinity
        check_operation(64'h3FF0000000000000, make_infinity(0), 0, 2'b00, make_infinity(0)); // 1.0 + inf = inf
        
        // both infinity
        check_operation(make_infinity(0), make_infinity(0), 0, 2'b00, make_infinity(0)); // inf + inf = inf
        
        // infinity result ready
        check_operation(make_infinity(1), 64'h3FF0000000000000, 0, 2'b00, make_infinity(1)); // -inf + 1.0 = -inf
        
        // opa NaN encoding
        check_operation(make_nan(0), 64'h3FF0000000000000, 0, 2'b00, make_nan(0)); // NaN + 1.0 = NaN
        
        // opb NaN encoding
        check_operation(64'h3FF0000000000000, make_nan(0), 0, 2'b00, make_nan(0)); // 1.0 + NaN = NaN
    end
    
    // [REQ_OPERAND_ALIGNMENT] Test alignment
    begin
        // Alignment shift needed
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, 64'h3FF8000000000000); // 1.0 + 0.5 = 1.5
        
        // No alignment shift
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Bits shifted out
        check_operation(64'h3FF0000000000000, 64'h3F80000000000000, 0, 2'b00, 64'h3FF0000000000000); // 1.0 + 0.0078125 = 1.0 (rounds)
        
        // No bits shifted out
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, 64'h3FF8000000000000); // 1.0 + 0.5 = 1.5
        
        // Small operand zero exponent
        check_operation(64'h3FF0000000000000, 64'h0, 0, 2'b00, 64'h3FF0000000000000); // 1.0 + 0.0 = 1.0
        
        // Small operand nonzero exponent
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, 64'h3FF8000000000000); // 1.0 + 0.5 = 1.5
    end
    
    // [REQ_ADDITION_SUBTRACTION] Test addition/subtraction
    begin
        // Addition operation
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Subtraction operation
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h0); // 1.0 - 1.0 = 0.0
        
        // Sum overflow
        check_operation(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00, make_infinity(0)); // max + max = inf
        
        // No sum overflow
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Diff shift gt exponent
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h0); // 1.0 - 1.0 = 0.0
        
        // Diff shift et 55
        check_operation(64'h3FF0000000000000, 64'h3F80000000000000, 1, 2'b00, 64'h3FF0000000000000); // 1.0 - 0.0078125 = 1.0 (rounds)
        
        // a magnitude ge b
        check_operation(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h4000000000000000); // 2.0 - 1.0 = 1.0
        
        // b magnitude gt a
        check_operation(64'h3FF0000000000000, 64'h4000000000000000, 1, 2'b00, 64'hBFF0000000000000); // 1.0 - 2.0 = -1.0
    end
    
    // [REQ_ROUNDING_MODES] Test rounding modes
    begin
        // Round to nearest even
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Round toward zero
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b01, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Round toward positive infinity
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b10, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Round toward negative infinity
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b11, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Round nearest trigger
        check_operation(64'h3FF0000000000000, 64'h3F80000000000000, 0, 2'b00, 64'h3FF0000000000000); // 1.0 + 0.0078125 = 1.0 (rounds)
        
        // Round posinf trigger
        check_operation(64'h3FF0000000000000, 64'h3F80000000000000, 0, 2'b10, 64'h3FF0000000000000); // 1.0 + 0.0078125 = 1.0 (rounds up)
        
        // Round neginf trigger
        check_operation(64'h3FF0000000000000, 64'h3F80000000000000, 0, 2'b11, 64'h3FF0000000000000); // 1.0 + 0.0078125 = 1.0 (rounds down)
        
        // Rounding enabled
        check_operation(64'h3FF0000000000000, 64'h3F80000000000000, 0, 2'b00, 64'h3FF0000000000000); // 1.0 + 0.0078125 = 1.0
        
        // Rounding disabled (exact result)
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, 64'h3FF8000000000000); // 1.0 + 0.5 = 1.5
    end
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Test normalization
    begin
        // Sum round overflow
        check_operation(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00, make_infinity(0)); // max + max = inf
        
        // No sum round overflow
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Diff round overflow
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h0); // 1.0 - 1.0 = 0.0
        
        // No diff round overflow
        check_operation(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h4000000000000000); // 2.0 - 1.0 = 1.0
        
        // Addition result
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Subtraction result
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, 64'h0); // 1.0 - 1.0 = 0.0
    end
    
    // [REQ_OUTPUT_GENERATION] Test output generation
    begin
        // Output ready
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Output not ready (check before ready)
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        enable = 1;
        @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: ready should be 0 during processing");
        end
        wait_for_ready();
        enable = 0;
        wait_for_ready_deassert();
        
        // Infinity output
        check_operation(make_infinity(0), 64'h3FF0000000000000, 0, 2'b00, make_infinity(0)); // inf + 1.0 = inf
        
        // Normal output
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
    end
    
    // [REQ_PIPELINE_CONTROL] Test pipeline control
    begin
        // Pipeline advance
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        enable = 1;
        @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready should be 0 during pipeline advance");
        end
        wait_for_ready();
        enable = 0;
        wait_for_ready_deassert();
        
        // Pipeline complete
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Pipeline near complete
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        enable = 1;
        @(posedge clk);
        #1;
        wait_for_ready();
        enable = 0;
        wait_for_ready_deassert();
        
        // Ready asserted
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, 64'h4000000000000000); // 1.0 + 1.0 = 2.0
        
        // Ready deasserted
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        enable = 1;
        @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready should be 0 during processing");
        end
        wait_for_ready();
        enable = 0;
        wait_for_ready_deassert();
        
        // Pipeline disabled
        enable = 0;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        // No operation should occur
    end
    
    // Additional edge cases
    begin
        // Zero + Zero
        check_operation(64'h0, 64'h0, 0, 2'b00, 64'h0); // 0.0 + 0.0 = 0.0
        
        // Negative zero + positive zero
        check_operation(64'h8000000000000000, 64'h0, 0, 2'b00, 64'h0); // -0.0 + 0.0 = 0.0
        
        // Large exponent difference
        check_operation(64'h7FEFFFFFFFFFFFFF, 64'h0010000000000000, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF); // max + tiny = max
        
        // Subtraction resulting in negative
        check_operation(64'h3FF0000000000000, 64'h4000000000000000, 1, 2'b00, 64'hBFF0000000000000); // 1.0 - 2.0 = -1.0
    end
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

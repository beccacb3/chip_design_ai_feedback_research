`timescale 1ns/1ps

module tb_REQ_ROUNDING_MODES;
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
        int timeout_count;
        
        // Wait for negedge to avoid races
        @(negedge clk);
        enable <= 1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        rmode <= rm;
        
        // Wait for ready with timeout using counter
        timeout_count = 0;
        while (ready !== 1 && timeout_count < 200) begin
            @(posedge clk);
            timeout_count++;
        end
        
        if (ready !== 1) begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready");
        end
        
        // Sample at negedge after ready
        @(negedge clk);
        enable <= 0;
        
        // Wait one more cycle to ensure pipeline drains
        @(negedge clk);
    endtask
    
    // Helper function to create double-precision values
    function automatic logic [63:0] make_double(
        input logic sign,
        input logic [10:0] exponent,
        input logic [51:0] mantissa
    );
        make_double = {sign, exponent, mantissa};
    endfunction
    
    // Check rounding for addition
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
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Addition rounding mode %0d: got %h, expected %h", rm, result, expected);
        end
        test_count++;
    endtask
    
    // Check rounding for subtraction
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
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Subtraction rounding mode %0d: got %h, expected %h", rm, result, expected);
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
        
        // 1.0 + 2^-53 + 2^-105 (just above halfway)
        // Should round up to 1.0+2^-52
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000001,  // 2^-53 + 2^-105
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
        
        // 1.5 + 2^-53 + 2^-105 (just above halfway)
        // Should round up to 1.5+2^-52
        check_rounding_add(
            64'h3FF8000000000000,  // 1.5
            64'h3CA0000000000001,  // 2^-53 + 2^-105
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
        
        // Negative result: -1.0 + 2^-53 (should truncate toward zero)
        check_rounding_add(
            64'hBFF0000000000000,  // -1.0
            64'h3CA0000000000000,  // 2^-53
            2'b01,
            64'hBFEFFFFFFFFFFFFF   // -1.0 + 2^-52 (truncated)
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
        
        // Negative result: -1.0 - 2^-53 (should round toward -inf)
        check_rounding_sub(
            64'hBFF0000000000000,  // -1.0
            64'h3CA0000000000000,  // 2^-53
            2'b10,
            64'hBFF0000000000001   // -1.0 - 2^-52 (toward -inf)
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
        
        // Negative result: -1.0 - 2^-53 (should round toward -inf)
        check_rounding_sub(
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
        
        // Test round_nearest_trigger: just above halfway
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3CA0000000000001,  // 2^-53 + 2^-105
            2'b00,
            64'h3FF0000000000001   // Round up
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
        
        // Exact result with different rounding modes
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            2'b10,
            64'h3FF8000000000000   // 1.5
        );
        
        check_rounding_add(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            2'b11,
            64'h3FF8000000000000   // 1.5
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Testbench timeout");
    end

endmodule

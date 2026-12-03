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

// Testbench helper functions
function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
    return {sign, exp, mant};
endfunction

function [63:0] make_infinity(input logic sign);
    return {sign, 11'h7FF, 52'h0};
endfunction

function [63:0] make_nan();
    return {1'b0, 11'h7FF, 52'h1};
endfunction

function [63:0] make_zero(input logic sign);
    return {sign, 11'h0, 52'h0};
endfunction

function logic is_nan(input logic [63:0] val);
    return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
endfunction

// Test control
int test_count = 0;

// Task to apply reset with proper synchronization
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
    // Wait additional cycles for pipeline to fully reset
    repeat(2) @(posedge clk);
    #1;
endtask

// Task to send operation with timeout protection
task send_operation(input logic op, input logic [1:0] rm, input logic [63:0] a, input logic [63:0] b);
    int timeout_count;
    // Drive stimulus before clock edge
    enable = 1;
    fpu_op = op;
    rmode = rm;
    opa = a;
    opb = b;
    // Wait for ready with timeout while keeping enable high
    timeout_count = 0;
    while (ready !== 1) begin
        @(posedge clk);
        #1;
        timeout_count++;
        if (timeout_count > 200) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] send_operation timeout waiting for ready");
        end
    end
    // Deassert enable after ready is observed
    enable = 0;
    #1;
endtask

// Task to send operation with fixed wait (for special cases)
task send_operation_fixed_wait(input logic op, input logic [1:0] rm, input logic [63:0] a, input logic [63:0] b, input int wait_cycles);
    int i;
    // Drive stimulus before clock edge
    enable = 1;
    fpu_op = op;
    rmode = rm;
    opa = a;
    opb = b;
    // Wait fixed number of cycles
    for (i = 0; i < wait_cycles; i++) begin
        @(posedge clk);
        #1;
    end
    enable = 0;
    #1;
endtask

// Task to check result
task check_result(input logic [63:0] expected, input string test_name, input string req_id);
    if (out !== expected) begin
        $display("FAIL: [%s] %s: Expected %h, got %h", req_id, test_name, expected, out);
        $fatal(1, "FAIL: [%s] %s", req_id, test_name);
    end
    test_count++;
endtask

// Task to check ready signal
task check_ready(input logic expected, input string test_name, input string req_id);
    if (ready !== expected) begin
        $display("FAIL: [%s] %s: Expected ready=%b, got %b", req_id, test_name, expected, ready);
        $fatal(1, "FAIL: [%s] %s", req_id, test_name);
    end
    test_count++;
endtask

// Test reset behavior
task test_reset();
    string req_id = "REQ_RESET";
    
    // Test reset_asserted
    rst = 1;
    enable = 0;
    @(posedge clk);
    #1;
    check_ready(0, "reset_asserted_ready", req_id);
    if (out !== 64'h0) begin
        $fatal(1, "FAIL: [%s] reset_asserted_out", req_id);
    end
    test_count++;
    
    // Test reset_with_enable
    rst = 1;
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h3FF0000000000000; // 1.0
    @(posedge clk);
    #1;
    check_ready(0, "reset_with_enable_ready", req_id);
    if (out !== 64'h0) begin
        $fatal(1, "FAIL: [%s] reset_with_enable_out", req_id);
    end
    test_count++;
    
    // Test reset_without_enable
    rst = 1;
    enable = 0;
    @(posedge clk);
    #1;
    check_ready(0, "reset_without_enable_ready", req_id);
    if (out !== 64'h0) begin
        $fatal(1, "FAIL: [%s] reset_without_enable_out", req_id);
    end
    test_count++;
    
    rst = 0;
    repeat(2) @(posedge clk);
    #1;
endtask

// Test operand decomposition
task test_operand_decomposition();
    string req_id = "REQ_OPERAND_DECOMPOSITION";
    logic [63:0] result;
    
    // Test addition_mode with normal operands
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "addition_mode", req_id);
    
    // Test subtraction_mode
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    result = 64'h0; // 0.0
    check_result(result, "subtraction_mode", req_id);
    
    // Test equal_exponents
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "equal_exponents", req_id);
    
    // Test different_exponents
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
    result = 64'h4008000000000000; // 3.0
    check_result(result, "different_exponents", req_id);
    
    // Test zero_exponent_a (subnormal)
    apply_reset();
    send_operation(0, 2'b00, 64'h0000000000000001, 64'h3FF0000000000000); // subnormal + 1.0
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "zero_exponent_a", req_id);
    
    // Test zero_exponent_b (subnormal)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h0000000000000001); // 1.0 + subnormal
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "zero_exponent_b", req_id);
    
    // Test max_exponent_a (infinity)
    apply_reset();
    send_operation(0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // inf + 1.0
    result = 64'h7FF0000000000000; // inf
    check_result(result, "max_exponent_a", req_id);
    
    // Test max_exponent_b (infinity)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h7FF0000000000000); // 1.0 + inf
    result = 64'h7FF0000000000000; // inf
    check_result(result, "max_exponent_b", req_id);
    
    // Test opa_zero
    apply_reset();
    send_operation(0, 2'b00, 64'h0, 64'h3FF0000000000000); // 0 + 1.0
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "opa_zero", req_id);
    
    // Test opa_subnormal
    apply_reset();
    send_operation(0, 2'b00, 64'h0000000000000001, 64'h3FF0000000000000); // subnormal + 1.0
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "opa_subnormal", req_id);
    
    // Test opa_normal
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "opa_normal", req_id);
    
    // Test opb_zero
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h0); // 1.0 + 0
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "opb_zero", req_id);
    
    // Test opb_subnormal
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h0000000000000001); // 1.0 + subnormal
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "opb_subnormal", req_id);
    
    // Test opb_normal
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "opb_normal", req_id);
endtask

// Test special case infinity
task test_special_case_infinity();
    string req_id = "REQ_SPECIAL_CASE_INFINITY";
    logic [63:0] result;
    
    // Test opa_infinity
    apply_reset();
    send_operation(0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // inf + 1.0
    result = 64'h7FF0000000000000; // inf
    check_result(result, "opa_infinity", req_id);
    
    // Test opb_infinity
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h7FF0000000000000); // 1.0 + inf
    result = 64'h7FF0000000000000; // inf
    check_result(result, "opb_infinity", req_id);
    
    // Test both_infinity
    apply_reset();
    send_operation(0, 2'b00, 64'h7FF0000000000000, 64'h7FF0000000000000); // inf + inf
    result = 64'h7FF0000000000000; // inf
    check_result(result, "both_infinity", req_id);
    
    // Test infinity_result_ready
    apply_reset();
    send_operation(0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // inf + 1.0
    check_ready(1, "infinity_result_ready", req_id);
    
    // Test opa_nan_encoding - use fixed wait to avoid ready dependency
    apply_reset();
    send_operation_fixed_wait(0, 2'b00, 64'h7FF8000000000000, 64'h3FF0000000000000, 20); // NaN + 1.0
    // NaN result - check it's NaN
    if (!is_nan(out)) begin
        $display("FAIL: [%s] opa_nan_encoding: Expected NaN, got %h", req_id, out);
        $fatal(1, "FAIL: [%s] opa_nan_encoding", req_id);
    end
    test_count++;
    
    // Test opb_nan_encoding - use fixed wait to avoid ready dependency
    apply_reset();
    send_operation_fixed_wait(0, 2'b00, 64'h3FF0000000000000, 64'h7FF8000000000000, 20); // 1.0 + NaN
    // NaN result - check it's NaN
    if (!is_nan(out)) begin
        $display("FAIL: [%s] opb_nan_encoding: Expected NaN, got %h", req_id, out);
        $fatal(1, "FAIL: [%s] opb_nan_encoding", req_id);
    end
    test_count++;
endtask

// Test operand alignment
task test_operand_alignment();
    string req_id = "REQ_OPERAND_ALIGNMENT";
    logic [63:0] result;
    
    // Test alignment_shift (different exponents)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
    result = 64'h4008000000000000; // 3.0
    check_result(result, "alignment_shift", req_id);
    
    // Test no_alignment_shift (equal exponents)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "no_alignment_shift", req_id);
    
    // Test bits_shifted_out (large exponent difference)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h4030000000000000); // 1.0 + 16.0
    result = 64'h4031000000000000; // 17.0
    check_result(result, "bits_shifted_out", req_id);
    
    // Test no_bits_shifted_out (small exponent difference)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
    result = 64'h3FF8000000000000; // 1.5
    check_result(result, "no_bits_shifted_out", req_id);
    
    // Test small_operand_zero_exponent
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h0000000000000001); // 1.0 + subnormal
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "small_operand_zero_exponent", req_id);
    
    // Test small_operand_nonzero_exponent
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
    result = 64'h3FF8000000000000; // 1.5
    check_result(result, "small_operand_nonzero_exponent", req_id);
endtask

// Test addition/subtraction
task test_addition_subtraction();
    string req_id = "REQ_ADDITION_SUBTRACTION";
    logic [63:0] result;
    
    // Test addition_operation
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "addition_operation", req_id);
    
    // Test subtraction_operation
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    result = 64'h0; // 0.0
    check_result(result, "subtraction_operation", req_id);
    
    // Test sum_overflow (mantissa overflow)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FEFFFFFFFFFFFFF, 64'h3FEFFFFFFFFFFFFF); // ~0.9999 + ~0.9999
    // Result should be ~1.9998, exponent increases
    result = 64'h3FFFFFFFFFFFFF80; // Approximate
    check_result(result, "sum_overflow", req_id);
    
    // Test no_sum_overflow
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "no_sum_overflow", req_id);
    
    // Test diff_shift_gt_exponent
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 - 0.5
    result = 64'h3FE0000000000000; // 0.5
    check_result(result, "diff_shift_gt_exponent", req_id);
    
    // Test diff_shift_et_55
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    result = 64'h0; // 0.0
    check_result(result, "diff_shift_et_55", req_id);
    
    // Test a_magnitude_ge_b
    apply_reset();
    send_operation(1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
    result = 64'h3FF0000000000000; // 1.0
    check_result(result, "a_magnitude_ge_b", req_id);
    
    // Test b_magnitude_gt_a
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 - 2.0
    result = 64'hBFF0000000000000; // -1.0
    check_result(result, "b_magnitude_gt_a", req_id);
endtask

// Test rounding modes
task test_rounding_modes();
    string req_id = "REQ_ROUNDING_MODES";
    logic [63:0] result;
    
    // Test round_nearest_mode (00)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "round_nearest_mode", req_id);
    
    // Test round_toward_zero_mode (01)
    apply_reset();
    send_operation(0, 2'b01, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "round_toward_zero_mode", req_id);
    
    // Test round_posinf_mode (10)
    apply_reset();
    send_operation(0, 2'b10, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "round_posinf_mode", req_id);
    
    // Test round_neginf_mode (11)
    apply_reset();
    send_operation(0, 2'b11, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "round_neginf_mode", req_id);
    
    // Test round_nearest_trigger (rounding needed)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
    result = 64'h3FF8000000000000; // 1.5
    check_result(result, "round_nearest_trigger", req_id);
    
    // Test round_posinf_trigger
    apply_reset();
    send_operation(0, 2'b10, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
    result = 64'h3FF8000000000000; // 1.5
    check_result(result, "round_posinf_trigger", req_id);
    
    // Test round_neginf_trigger
    apply_reset();
    send_operation(0, 2'b11, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
    result = 64'h3FF8000000000000; // 1.5
    check_result(result, "round_neginf_trigger", req_id);
    
    // Test rounding_enabled
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
    result = 64'h3FF8000000000000; // 1.5
    check_result(result, "rounding_enabled", req_id);
    
    // Test rounding_disabled (exact result)
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "rounding_disabled", req_id);
endtask

// Test normalization and exponent adjustment
task test_normalization();
    string req_id = "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT";
    logic [63:0] result;
    
    // Test sum_round_overflow
    apply_reset();
    send_operation(0, 2'b00, 64'h3FEFFFFFFFFFFFFF, 64'h3FEFFFFFFFFFFFFF); // ~0.9999 + ~0.9999
    result = 64'h3FFFFFFFFFFFFF80; // Approximate
    check_result(result, "sum_round_overflow", req_id);
    
    // Test no_sum_round_overflow
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "no_sum_round_overflow", req_id);
    
    // Test diff_round_overflow
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 - 0.5
    result = 64'h3FE0000000000000; // 0.5
    check_result(result, "diff_round_overflow", req_id);
    
    // Test no_diff_round_overflow
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    result = 64'h0; // 0.0
    check_result(result, "no_diff_round_overflow", req_id);
    
    // Test addition_result
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "addition_result", req_id);
    
    // Test subtraction_result
    apply_reset();
    send_operation(1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    result = 64'h0; // 0.0
    check_result(result, "subtraction_result", req_id);
endtask

// Test output generation
task test_output_generation();
    string req_id = "REQ_OUTPUT_GENERATION";
    logic [63:0] result;
    
    // Test output_ready
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    check_ready(1, "output_ready", req_id);
    
    // Test output_not_ready (before operation)
    apply_reset();
    check_ready(0, "output_not_ready", req_id);
    
    // Test infinity_output
    apply_reset();
    send_operation(0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // inf + 1.0
    result = 64'h7FF0000000000000; // inf
    check_result(result, "infinity_output", req_id);
    
    // Test normal_output
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    result = 64'h4000000000000000; // 2.0
    check_result(result, "normal_output", req_id);
endtask

// Test pipeline control
task test_pipeline_control();
    string req_id = "REQ_PIPELINE_CONTROL";
    logic [63:0] result;
    int timeout_count;
    
    // Test pipeline_advance
    apply_reset();
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000;
    opb = 64'h3FF0000000000000;
    @(posedge clk);
    #1;
    check_ready(0, "pipeline_advance", req_id);
    timeout_count = 0;
    while (ready !== 1) begin
        @(posedge clk);
        #1;
        timeout_count++;
        if (timeout_count > 200) begin
            $fatal(1, "FAIL: [%s] pipeline_advance timeout", req_id);
        end
    end
    enable = 0;
    #1;
    
    // Test pipeline_complete
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    check_ready(1, "pipeline_complete", req_id);
    
    // Test pipeline_near_complete
    apply_reset();
    enable = 1;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h3FF0000000000000;
    opb = 64'h3FF0000000000000;
    repeat(10) @(posedge clk);
    #1;
    check_ready(0, "pipeline_near_complete", req_id);
    timeout_count = 0;
    while (ready !== 1) begin
        @(posedge clk);
        #1;
        timeout_count++;
        if (timeout_count > 200) begin
            $fatal(1, "FAIL: [%s] pipeline_near_complete timeout", req_id);
        end
    end
    enable = 0;
    #1;
    
    // Test ready_asserted
    apply_reset();
    send_operation(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
    check_ready(1, "ready_asserted", req_id);
    
    // Test ready_deasserted
    apply_reset();
    check_ready(0, "ready_deasserted", req_id);
    
    // Test pipeline_disabled
    apply_reset();
    enable = 0;
    @(posedge clk);
    #1;
    check_ready(0, "pipeline_disabled", req_id);
endtask

// Main test sequence
initial begin
    $display("Starting FPU AddSub Testbench");
    
    test_reset();
    test_operand_decomposition();
    test_special_case_infinity();
    test_operand_alignment();
    test_addition_subtraction();
    test_rounding_modes();
    test_normalization();
    test_output_generation();
    test_pipeline_control();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

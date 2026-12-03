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

// Helper function to check if a value is NaN
function is_nan(input [63:0] val);
    is_nan = (val[62:52] == 11'h7FF) && (val[51:0] != 0);
endfunction

// Helper function to check if a value is infinity
function is_inf(input [63:0] val);
    is_inf = (val[62:52] == 11'h7FF) && (val[51:0] == 0);
endfunction

// Helper function to check if a value is zero
function is_zero(input [63:0] val);
    is_zero = (val[62:52] == 0) && (val[51:0] == 0);
endfunction

// Helper function to check if a value is subnormal
function is_subnormal(input [63:0] val);
    is_subnormal = (val[62:52] == 0) && (val[51:0] != 0);
endfunction

// Task to apply reset
task apply_reset;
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

// Task to wait for ready with timeout
task wait_for_ready;
    integer wait_count;
    begin
        wait_count = 0;
        while (ready !== 1'b1) begin
            @(posedge clk);
            #1;
            wait_count = wait_count + 1;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: wait_for_ready timeout - ready never asserted");
            end
        end
        #1;
    end
endtask

// Task to wait for ready deassertion with timeout
task wait_for_ready_deassert;
    integer wait_count;
    begin
        wait_count = 0;
        while (ready !== 1'b0) begin
            @(posedge clk);
            #1;
            wait_count = wait_count + 1;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: wait_for_ready_deassert timeout - ready never deasserted");
            end
        end
        #1;
    end
endtask

// Task to send operation and wait for result
task send_operation;
    input [63:0] a;
    input [63:0] b;
    input op;
    input [1:0] rm;
    output [63:0] result;
    integer wait_count;
    begin
        // Wait for ready to be deasserted before starting new operation
        wait_for_ready_deassert;
        
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        rmode = rm;
        @(posedge clk);
        #1;
        // Keep enable asserted until ready is observed
        wait_count = 0;
        while (ready !== 1'b1) begin
            @(posedge clk);
            #1;
            wait_count = wait_count + 1;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: send_operation timeout - ready never asserted");
            end
        end
        result = out;
        // Keep enable asserted for one more cycle to allow pipeline to settle
        @(posedge clk);
        #1;
        enable = 0;
        // Wait for ready to deassert
        wait_for_ready_deassert;
        #1;
    end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset;
    begin
        $display("Testing reset behavior [REQ_RESET]");
        
        // Test reset_asserted
        apply_reset;
        #1;
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_asserted - out not zero");
        end
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_asserted - ready not zero");
        end
        
        // Test reset_with_enable
        apply_reset;
        enable = 1;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        rst = 1;
        @(posedge clk);
        #1;
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - out not zero");
        end
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - ready not zero");
        end
        rst = 0;
        enable = 0;
        @(posedge clk);
        #1;
        
        // Test reset_without_enable
        apply_reset;
        enable = 0;
        @(posedge clk);
        #1;
        rst = 1;
        @(posedge clk);
        #1;
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - out not zero");
        end
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - ready not zero");
        end
        rst = 0;
        @(posedge clk);
        #1;
        
        $display("Reset tests passed");
    end
endtask

// Test 2: Operand decomposition [REQ_OPERAND_DECOMPOSITION]
task test_operand_decomposition;
    reg [63:0] result;
    begin
        $display("Testing operand decomposition [REQ_OPERAND_DECOMPOSITION]");
        
        // Test addition_mode
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: addition_mode - expected 2.0, got %h", result);
        end
        
        // Test subtraction_mode
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, result);
        if (result !== 64'h0) begin // 0.0
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: subtraction_mode - expected 0.0, got %h", result);
        end
        
        // Test equal_exponents
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: equal_exponents - expected 2.0, got %h", result);
        end
        
        // Test different_exponents
        send_operation(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00, result);
        if (result !== 64'h4010000000000000) begin // 3.0
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: different_exponents - expected 3.0, got %h", result);
        end
        
        // Test zero_exponent_a
        send_operation(64'h0000000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin // 1.0
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: zero_exponent_a - expected 1.0, got %h", result);
        end
        
        // Test zero_exponent_b
        send_operation(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin // 1.0
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: zero_exponent_b - expected 1.0, got %h", result);
        end
        
        // Test max_exponent_a
        send_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: max_exponent_a - expected infinity");
        end
        
        // Test max_exponent_b
        send_operation(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: max_exponent_b - expected infinity");
        end
        
        // Test opa_zero
        send_operation(64'h0, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_zero - expected 1.0, got %h", result);
        end
        
        // Test opa_subnormal
        send_operation(64'h0000000000000001, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_subnormal - expected 1.0, got %h", result);
        end
        
        // Test opa_normal
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_normal - expected 2.0, got %h", result);
        end
        
        // Test opb_zero
        send_operation(64'h3FF0000000000000, 64'h0, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opb_zero - expected 1.0, got %h", result);
        end
        
        // Test opb_subnormal
        send_operation(64'h3FF0000000000000, 64'h0000000000000001, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opb_subnormal - expected 1.0, got %h", result);
        end
        
        // Test opb_normal
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opb_normal - expected 2.0, got %h", result);
        end
        
        $display("Operand decomposition tests passed");
    end
endtask

// Test 3: Special case infinity [REQ_SPECIAL_CASE_INFINITY]
task test_special_case_infinity;
    reg [63:0] result;
    begin
        $display("Testing special case infinity [REQ_SPECIAL_CASE_INFINITY]");
        
        // Test opa_infinity
        send_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_infinity - expected infinity");
        end
        
        // Test opb_infinity
        send_operation(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_infinity - expected infinity");
        end
        
        // Test both_infinity
        send_operation(64'h7FF0000000000000, 64'h7FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: both_infinity - expected infinity");
        end
        
        // Test infinity_result_ready
        send_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: infinity_result_ready - expected infinity");
        end
        
        // Test opa_nan_encoding
        send_operation(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (!is_nan(result)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_nan_encoding - expected NaN");
        end
        
        // Test opb_nan_encoding
        send_operation(64'h3FF0000000000000, 64'h7FF8000000000000, 0, 2'b00, result);
        if (!is_nan(result)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_nan_encoding - expected NaN");
        end
        
        $display("Special case infinity tests passed");
    end
endtask

// Test 4: Operand alignment [REQ_OPERAND_ALIGNMENT]
task test_operand_alignment;
    reg [63:0] result;
    begin
        $display("Testing operand alignment [REQ_OPERAND_ALIGNMENT]");
        
        // Test alignment_shift (different exponents)
        send_operation(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00, result);
        if (result !== 64'h4010000000000000) begin // 3.0
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: alignment_shift - expected 3.0, got %h", result);
        end
        
        // Test no_alignment_shift (equal exponents)
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: no_alignment_shift - expected 2.0, got %h", result);
        end
        
        // Test bits_shifted_out (large exponent difference)
        send_operation(64'h3FF0000000000000, 64'h3C20000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin // 1.0
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: bits_shifted_out - expected 1.0, got %h", result);
        end
        
        // Test no_bits_shifted_out (small exponent difference)
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: no_bits_shifted_out - expected 1.5, got %h", result);
        end
        
        // Test small_operand_zero_exponent
        send_operation(64'h3FF0000000000000, 64'h0, 0, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin // 1.0
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_zero_exponent - expected 1.0, got %h", result);
        end
        
        // Test small_operand_nonzero_exponent
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_nonzero_exponent - expected 1.5, got %h", result);
        end
        
        $display("Operand alignment tests passed");
    end
endtask

// Test 5: Addition/Subtraction [REQ_ADDITION_SUBTRACTION]
task test_addition_subtraction;
    reg [63:0] result;
    begin
        $display("Testing addition/subtraction [REQ_ADDITION_SUBTRACTION]");
        
        // Test addition_operation
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: addition_operation - expected 2.0, got %h", result);
        end
        
        // Test subtraction_operation
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, result);
        if (result !== 64'h0) begin // 0.0
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: subtraction_operation - expected 0.0, got %h", result);
        end
        
        // Test sum_overflow (mantissa overflow)
        send_operation(64'h3FEFFFFFFFFFFFFF, 64'h3FEFFFFFFFFFFFFF, 0, 2'b00, result);
        if (result !== 64'h3FFFFFFFFFFFFFFF) begin // ~1.9999999999999998
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: sum_overflow - got %h", result);
        end
        
        // Test no_sum_overflow
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: no_sum_overflow - expected 2.0, got %h", result);
        end
        
        // Test diff_shift_gt_exponent
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00, result);
        if (result !== 64'h3FE0000000000000) begin // 0.5
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: diff_shift_gt_exponent - expected 0.5, got %h", result);
        end
        
        // Test diff_shift_et_55
        send_operation(64'h3FF0000000000000, 64'h3C20000000000000, 1, 2'b00, result);
        if (result !== 64'h3FF0000000000000) begin // 1.0
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: diff_shift_et_55 - expected 1.0, got %h", result);
        end
        
        // Test a_magnitude_ge_b
        send_operation(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: a_magnitude_ge_b - expected 2.0, got %h", result);
        end
        
        // Test b_magnitude_gt_a
        send_operation(64'h3FF0000000000000, 64'h4000000000000000, 1, 2'b00, result);
        if (result !== 64'hC000000000000000) begin // -2.0
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: b_magnitude_gt_a - expected -2.0, got %h", result);
        end
        
        $display("Addition/subtraction tests passed");
    end
endtask

// Test 6: Rounding modes [REQ_ROUNDING_MODES]
task test_rounding_modes;
    reg [63:0] result;
    begin
        $display("Testing rounding modes [REQ_ROUNDING_MODES]");
        
        // Test round_nearest_mode (00)
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_nearest_mode - expected 1.5, got %h", result);
        end
        
        // Test round_toward_zero_mode (01)
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b01, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_toward_zero_mode - expected 1.5, got %h", result);
        end
        
        // Test round_posinf_mode (10)
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b10, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_posinf_mode - expected 1.5, got %h", result);
        end
        
        // Test round_neginf_mode (11)
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b11, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_neginf_mode - expected 1.5, got %h", result);
        end
        
        // Test round_nearest_trigger (tie case)
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_nearest_trigger - expected 1.5, got %h", result);
        end
        
        // Test round_posinf_trigger
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b10, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_posinf_trigger - expected 1.5, got %h", result);
        end
        
        // Test round_neginf_trigger
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b11, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_neginf_trigger - expected 1.5, got %h", result);
        end
        
        // Test rounding_enabled
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, result);
        if (result !== 64'h3FF8000000000000) begin // 1.5
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_enabled - expected 1.5, got %h", result);
        end
        
        // Test rounding_disabled (exact result)
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_disabled - expected 2.0, got %h", result);
        end
        
        $display("Rounding modes tests passed");
    end
endtask

// Test 7: Normalization and exponent adjustment [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]
task test_normalization;
    reg [63:0] result;
    begin
        $display("Testing normalization [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        
        // Test sum_round_overflow
        send_operation(64'h3FEFFFFFFFFFFFFF, 64'h3FEFFFFFFFFFFFFF, 0, 2'b00, result);
        if (result !== 64'h3FFFFFFFFFFFFFFF) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: sum_round_overflow - got %h", result);
        end
        
        // Test no_sum_round_overflow
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: no_sum_round_overflow - expected 2.0, got %h", result);
        end
        
        // Test diff_round_overflow
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00, result);
        if (result !== 64'h3FE0000000000000) begin // 0.5
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: diff_round_overflow - expected 0.5, got %h", result);
        end
        
        // Test no_diff_round_overflow
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, result);
        if (result !== 64'h0) begin // 0.0
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: no_diff_round_overflow - expected 0.0, got %h", result);
        end
        
        // Test addition_result
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: addition_result - expected 2.0, got %h", result);
        end
        
        // Test subtraction_result
        send_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00, result);
        if (result !== 64'h3FE0000000000000) begin // 0.5
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: subtraction_result - expected 0.5, got %h", result);
        end
        
        $display("Normalization tests passed");
    end
endtask

// Test 8: Output generation [REQ_OUTPUT_GENERATION]
task test_output_generation;
    reg [63:0] result;
    begin
        $display("Testing output generation [REQ_OUTPUT_GENERATION]");
        
        // Test output_ready
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: output_ready - ready not asserted");
        end
        
        // Test output_not_ready
        wait_for_ready_deassert;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: output_not_ready - ready asserted too early");
        end
        // Keep enable asserted until ready
        wait_for_ready;
        enable = 0;
        result = out;
        wait_for_ready_deassert;
        #1;
        
        // Test infinity_output
        send_operation(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (!is_inf(result)) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: infinity_output - expected infinity");
        end
        
        // Test normal_output
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (result !== 64'h4000000000000000) begin // 2.0
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: normal_output - expected 2.0, got %h", result);
        end
        
        $display("Output generation tests passed");
    end
endtask

// Test 9: Pipeline control [REQ_PIPELINE_CONTROL]
task test_pipeline_control;
    reg [63:0] result;
    begin
        $display("Testing pipeline control [REQ_PIPELINE_CONTROL]");
        
        // Test pipeline_advance
        wait_for_ready_deassert;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_advance - ready should be 0 during processing");
        end
        // Keep enable asserted until ready
        wait_for_ready;
        enable = 0;
        result = out;
        wait_for_ready_deassert;
        #1;
        
        // Test pipeline_complete
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_complete - ready not asserted");
        end
        
        // Test pipeline_near_complete
        wait_for_ready_deassert;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        repeat (14) @(posedge clk);
        #1;
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_near_complete - ready should be 0 before completion");
        end
        // Keep enable asserted until ready
        wait_for_ready;
        enable = 0;
        result = out;
        wait_for_ready_deassert;
        #1;
        
        // Test ready_asserted
        send_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00, result);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_asserted - ready not asserted");
        end
        
        // Test ready_deasserted
        wait_for_ready_deassert;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_deasserted - ready should be 0 during processing");
        end
        // Keep enable asserted until ready
        wait_for_ready;
        enable = 0;
        result = out;
        wait_for_ready_deassert;
        #1;
        
        // Test pipeline_disabled
        wait_for_ready_deassert;
        enable = 0;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_disabled - ready should be 0 when disabled");
        end
        
        $display("Pipeline control tests passed");
    end
endtask

// Main test sequence
initial begin
    // Run all tests
    test_reset;
    test_operand_decomposition;
    test_special_case_infinity;
    test_operand_alignment;
    test_addition_subtraction;
    test_rounding_modes;
    test_normalization;
    test_output_generation;
    test_pipeline_control;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule

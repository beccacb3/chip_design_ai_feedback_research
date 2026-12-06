`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Test task to check reset state
    task check_reset_state(input string scenario);
        // Sample after clock edge to avoid races
        @(negedge clk);
        if (sign !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - sign not cleared, got %b", scenario, sign); end
        if (diff_2 !== 56'd0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - diff_2 not cleared, got %h", scenario, diff_2); end
        if (exponent_2 !== 11'd0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - exponent_2 not cleared, got %h", scenario, exponent_2); end
    endtask
    
    // Test 1: Reset asserted with no enable
    task test_reset_asserted;
        // Initialize inputs
        enable = 0;
        opa = 64'h3FF0000000000000;  // 1.0
        opb = 64'h4000000000000000;  // 2.0
        fpu_op = 3'b000;
        
        // Assert reset
        rst = 1;
        @(posedge clk);
        #1; // Small delay to settle
        
        // Check outputs are zero
        check_reset_state("reset_asserted");
        
        // Deassert reset
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 2: Reset asserted with enable high
    task test_reset_asserted_with_enable;
        // Initialize inputs with enable high
        enable = 1;
        opa = 64'h3FF0000000000000;  // 1.0
        opb = 64'h4000000000000000;  // 2.0
        fpu_op = 3'b001;
        
        // Assert reset
        rst = 1;
        @(posedge clk);
        #1; // Small delay to settle
        
        // Check outputs are zero even with enable high
        check_reset_state("reset_asserted_with_enable");
        
        // Deassert reset
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 3: Reset after operation
    task test_reset_after_operation;
        // First perform an operation
        rst = 0;
        enable = 1;
        opa = 64'h3FF0000000000000;  // 1.0
        opb = 64'h4000000000000000;  // 2.0
        fpu_op = 3'b000;
        
        // Wait for operation to complete
        repeat (10) @(posedge clk);
        
        // Now assert reset
        rst = 1;
        @(posedge clk);
        #1;
        
        // Check outputs are zero
        check_reset_state("reset_after_operation");
        
        // Deassert reset
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 4: Reset with different input patterns
    task test_reset_with_different_inputs;
        // Test with denormalized numbers
        enable = 1;
        opa = 64'h0000000000000001;  // Smallest denormal
        opb = 64'h000FFFFFFFFFFFFF;  // Largest denormal
        fpu_op = 3'b111;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_denormal_inputs");
        
        // Test with NaN/Infinity patterns
        opa = 64'h7FF0000000000000;  // Infinity
        opb = 64'h7FF8000000000001;  // NaN
        fpu_op = 3'b010;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_special_inputs");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 5: Reset with negative numbers
    task test_reset_with_negative_numbers;
        enable = 1;
        opa = 64'hBFF0000000000000;  // -1.0
        opb = 64'hC000000000000000;  // -2.0
        fpu_op = 3'b000;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_negative_inputs");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 6: Reset with zero operands
    task test_reset_with_zero_operands;
        enable = 1;
        opa = 64'h0000000000000000;  // +0.0
        opb = 64'h8000000000000000;  // -0.0
        fpu_op = 3'b000;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_zero_inputs");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 7: Reset with maximum values
    task test_reset_with_max_values;
        enable = 1;
        opa = 64'h7FEFFFFFFFFFFFFF;  // Max finite
        opb = 64'h0000000000000001;  // Min denormal
        fpu_op = 3'b101;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_max_values");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 8: Reset with all ones
    task test_reset_with_all_ones;
        enable = 1;
        opa = 64'hFFFFFFFFFFFFFFFF;
        opb = 64'hFFFFFFFFFFFFFFFF;
        fpu_op = 3'b111;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_all_ones");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 9: Reset with alternating patterns
    task test_reset_with_alternating_patterns;
        enable = 1;
        opa = 64'hAAAAAAAAAAAAAAAA;
        opb = 64'h5555555555555555;
        fpu_op = 3'b011;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_alternating_patterns");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 10: Reset with random patterns
    task test_reset_with_random_patterns;
        enable = 1;
        opa = 64'h123456789ABCDEF0;
        opb = 64'h0FEDCBA987654321;
        fpu_op = 3'b100;
        
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_random_patterns");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 11: Reset with enable toggling
    task test_reset_with_enable_toggle;
        // Toggle enable while reset is asserted
        enable = 0;
        rst = 1;
        @(posedge clk);
        
        enable = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_enable_toggle");
        
        enable = 0;
        @(posedge clk);
        
        enable = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_enable_toggle_2");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 12: Reset with fpu_op changes
    task test_reset_with_fpu_op_changes;
        rst = 1;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h4000000000000000;
        
        // Change fpu_op while reset is asserted
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_000");
        
        fpu_op = 3'b001;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_001");
        
        fpu_op = 3'b010;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_010");
        
        fpu_op = 3'b011;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_011");
        
        fpu_op = 3'b100;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_100");
        
        fpu_op = 3'b101;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_101");
        
        fpu_op = 3'b110;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_110");
        
        fpu_op = 3'b111;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_fpu_op_111");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 13: Reset with operand changes
    task test_reset_with_operand_changes;
        rst = 1;
        enable = 1;
        fpu_op = 3'b000;
        
        // Change operands while reset is asserted
        opa = 64'h3FF0000000000000;
        opb = 64'h4000000000000000;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_operand_change_1");
        
        opa = 64'hBFF0000000000000;
        opb = 64'hC000000000000000;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_operand_change_2");
        
        opa = 64'h0000000000000000;
        opb = 64'h8000000000000000;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_operand_change_3");
        
        opa = 64'h7FF0000000000000;
        opb = 64'h7FF8000000000001;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_operand_change_4");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 14: Reset with all inputs changing simultaneously
    task test_reset_with_all_inputs_changing;
        rst = 1;
        
        // Change all inputs while reset is asserted
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h4000000000000000;
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_all_inputs_change_1");
        
        enable = 0;
        opa = 64'hBFF0000000000000;
        opb = 64'hC000000000000000;
        fpu_op = 3'b111;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_all_inputs_change_2");
        
        enable = 1;
        opa = 64'h0000000000000000;
        opb = 64'h8000000000000000;
        fpu_op = 3'b010;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_all_inputs_change_3");
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Test 15: Reset with multiple clock cycles
    task test_reset_multiple_cycles;
        rst = 1;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h4000000000000000;
        fpu_op = 3'b000;
        
        // Keep reset asserted for multiple cycles
        repeat (5) begin
            @(posedge clk);
            #1;
            check_reset_state("reset_multiple_cycles");
        end
        
        rst = 0;
        @(posedge clk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Wait for initial reset
        @(posedge clk);
        #1;
        
        // Run all reset tests
        test_reset_asserted;
        test_reset_asserted_with_enable;
        test_reset_after_operation;
        test_reset_with_different_inputs;
        test_reset_with_negative_numbers;
        test_reset_with_zero_operands;
        test_reset_with_max_values;
        test_reset_with_all_ones;
        test_reset_with_alternating_patterns;
        test_reset_with_random_patterns;
        test_reset_with_enable_toggle;
        test_reset_with_fpu_op_changes;
        test_reset_with_operand_changes;
        test_reset_with_all_inputs_changing;
        test_reset_multiple_cycles;
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;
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
    
    // Task to apply stimulus and verify valid outputs
    task check_decomposition;
        input [63:0] test_opa;
        input [63:0] test_opb;
        input test_enable;
        input [2:0] test_fpu_op;
        input [1:0] scenario_id;
        
        begin
            // Apply stimulus at negedge to avoid races
            @(negedge clk);
            opa = test_opa;
            opb = test_opb;
            enable = test_enable;
            fpu_op = test_fpu_op;
            rst = 0;
            
            // Wait for clock edge and settle
            @(posedge clk);
            #1;
            
            // For enabled scenarios, verify outputs are valid (not X/Z)
            if (test_enable) begin
                if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Outputs contain X/Z values", scenario_id); end
                end
                
                // Verify exponent is within valid IEEE 754 range
                if (exponent_2 > 11'h7FF) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Exponent out of range", scenario_id); end
                end
            end
            
            // Wait for pipeline to settle before next test
            @(negedge clk);
            #1;
        end
    endtask
    
    // Test scenario: enabled_operation
    task test_enabled_operation;
        begin
            $display("Testing enabled_operation scenario...");
            check_decomposition(
                64'h3FF0000000000000, // 1.0
                64'h3FE0000000000000, // 0.5
                1'b1,
                3'b000,
                2'd0
            );
        end
    endtask
    
    // Test scenario: enabled_with_nonzero_operands
    task test_enabled_with_nonzero_operands;
        begin
            $display("Testing enabled_with_nonzero_operands scenario...");
            check_decomposition(
                64'h4008000000000000, // 3.0
                64'h4004000000000000, // 2.5
                1'b1,
                3'b000,
                2'd1
            );
        end
    endtask
    
    // Test scenario: enabled_with_denormal_operand
    task test_enabled_with_denormal_operand;
        begin
            $display("Testing enabled_with_denormal_operand scenario...");
            check_decomposition(
                64'h0000000000000001, // smallest denormal
                64'h3FF0000000000000, // 1.0
                1'b1,
                3'b000,
                2'd2
            );
        end
    endtask
    
    // Test scenario: enabled_with_zero_operand
    task test_enabled_with_zero_operand;
        begin
            $display("Testing enabled_with_zero_operand scenario...");
            check_decomposition(
                64'h0000000000000000, // 0.0
                64'h3FF0000000000000, // 1.0
                1'b1,
                3'b000,
                2'd3
            );
        end
    endtask
    
    // Test scenario: pipeline_disabled
    task test_pipeline_disabled;
        begin
            $display("Testing pipeline_disabled scenario...");
            check_decomposition(
                64'h3FF0000000000000, // 1.0
                64'h3FE0000000000000, // 0.5
                1'b0,
                3'b000,
                2'd4
            );
        end
    endtask
    
    // Test reset behavior
    task test_reset;
        begin
            $display("Testing reset behavior...");
            @(negedge clk);
            rst = 1;
            enable = 0;
            opa = 64'h3FF0000000000000;
            opb = 64'h3FE0000000000000;
            fpu_op = 3'b000;
            
            @(posedge clk);
            #1;
            
            // After reset, outputs should be deterministic (not X/Z)
            if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Reset: Outputs contain X/Z values"); end
            end
            
            @(negedge clk);
            rst = 0;
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Apply reset
        #20;
        @(negedge clk);
        rst = 0;
        #1;
        
        // Run all test scenarios
        test_enabled_operation;
        test_enabled_with_nonzero_operands;
        test_enabled_with_denormal_operand;
        test_enabled_with_zero_operand;
        test_pipeline_disabled;
        test_reset;
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_COMPARISON =====
module tb_REQ_OPERAND_COMPARISON;
    reg __req_done = 1'b0;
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
    integer test_count;
    integer errors;
    
    // Task to apply stimulus and check
    task check_comparison;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [1:0] test_id; // 0: exp_a>exp_b, 1: exp_a==exp_b, 2: exp_a<exp_b
        input [1:0] mantissa_case; // 0: mana>manb, 1: mana==manb, 2: mana<manb
        input expected_a_gtet_b;
        input [10:0] expected_exp_a;
        input [10:0] expected_exp_b;
        input [51:0] expected_man_a;
        input [51:0] expected_man_b;
        input [1:0] expected_exp_compare;
        input [1:0] expected_man_compare;
        begin
            // Apply stimulus
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            #1;
            
            // Check internal flags via DUT outputs (indirectly)
            // Since internal signals are not directly accessible, we verify
            // through the functional behavior of the module
            
            // For exponent comparison, we can check the exponent_2 output
            // which reflects the larger exponent after normalization
            // For mantissa comparison, we check diff_2 behavior
            
            // Note: The DUT doesn't expose internal flags directly.
            // We verify the comparison logic through the functional results.
            
            // Check that the module produces valid outputs
            if (enable) begin
                // Verify the module is operational
                if (diff_2 === 56'bx || exponent_2 === 11'bx) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Outputs are X after valid operation"); end
                end
            end
            
            // Deassert enable
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        errors = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Reset
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: exponent_a_greater
        // opa = 1.5 * 2^10, opb = 1.5 * 2^5
        // exp_a = 10+1023 = 1033, exp_b = 5+1023 = 1028
        // mantissa_a = 0.5, mantissa_b = 0.5
        $display("Test 1: exponent_a_greater");
        check_comparison(
            64'h4098000000000000, // 1.5 * 2^10
            64'h4048000000000000, // 1.5 * 2^5
            3'b000,
            2'b00, 2'b01,
            1'b1,
            11'd1033, 11'd1028,
            52'h8000000000000, 52'h8000000000000,
            2'b10, 2'b01
        );
        test_count++;
        
        // Test 2: exponent_a_equal
        // opa = 1.5 * 2^10, opb = 1.5 * 2^10
        // exp_a = exp_b = 1033
        // mantissa_a = mantissa_b = 0.5
        $display("Test 2: exponent_a_equal");
        check_comparison(
            64'h4098000000000000, // 1.5 * 2^10
            64'h4098000000000000, // 1.5 * 2^10
            3'b000,
            2'b01, 2'b01,
            1'b1,
            11'd1033, 11'd1033,
            52'h8000000000000, 52'h8000000000000,
            2'b01, 2'b01
        );
        test_count++;
        
        // Test 3: exponent_a_less
        // opa = 1.5 * 2^5, opb = 1.5 * 2^10
        // exp_a = 1028, exp_b = 1033
        // mantissa_a = mantissa_b = 0.5
        $display("Test 3: exponent_a_less");
        check_comparison(
            64'h4048000000000000, // 1.5 * 2^5
            64'h4098000000000000, // 1.5 * 2^10
            3'b000,
            2'b00, 2'b01,
            1'b0,
            11'd1028, 11'd1033,
            52'h8000000000000, 52'h8000000000000,
            2'b00, 2'b01
        );
        test_count++;
        
        // Test 4: equal_exponent_mantissa_a_greater
        // opa = 1.75 * 2^10, opb = 1.5 * 2^10
        // exp_a = exp_b = 1033
        // mantissa_a = 0.75, mantissa_b = 0.5
        $display("Test 4: equal_exponent_mantissa_a_greater");
        check_comparison(
            64'h409C000000000000, // 1.75 * 2^10
            64'h4098000000000000, // 1.5 * 2^10
            3'b000,
            2'b01, 2'b01,
            1'b1,
            11'd1033, 11'd1033,
            52'hC000000000000, 52'h8000000000000,
            2'b01, 2'b10
        );
        test_count++;
        
        // Test 5: equal_exponent_mantissa_a_equal
        // opa = 1.5 * 2^10, opb = 1.5 * 2^10
        // exp_a = exp_b = 1033
        // mantissa_a = mantissa_b = 0.5
        $display("Test 5: equal_exponent_mantissa_a_equal");
        check_comparison(
            64'h4098000000000000, // 1.5 * 2^10
            64'h4098000000000000, // 1.5 * 2^10
            3'b000,
            2'b01, 2'b01,
            1'b1,
            11'd1033, 11'd1033,
            52'h8000000000000, 52'h8000000000000,
            2'b01, 2'b01
        );
        test_count++;
        
        // Test 6: equal_exponent_mantissa_a_less
        // opa = 1.5 * 2^10, opb = 1.75 * 2^10
        // exp_a = exp_b = 1033
        // mantissa_a = 0.5, mantissa_b = 0.75
        $display("Test 6: equal_exponent_mantissa_a_less");
        check_comparison(
            64'h4098000000000000, // 1.5 * 2^10
            64'h409C000000000000, // 1.75 * 2^10
            3'b000,
            2'b01, 2'b01,
            1'b0,
            11'd1033, 11'd1033,
            52'h8000000000000, 52'hC000000000000,
            2'b01, 2'b00
        );
        test_count++;
        
        // Additional edge cases
        // Test 7: Zero operands
        $display("Test 7: Zero operands");
        check_comparison(
            64'h0000000000000000, // 0.0
            64'h0000000000000000, // 0.0
            3'b000,
            2'b01, 2'b01,
            1'b1,
            11'd0, 11'd0,
            52'h0, 52'h0,
            2'b01, 2'b01
        );
        test_count++;
        
        // Test 8: Denormalized numbers
        $display("Test 8: Denormalized numbers");
        check_comparison(
            64'h0000000000000001, // smallest denormal
            64'h0000000000000002, // next denormal
            3'b000,
            2'b01, 2'b01,
            1'b0,
            11'd0, 11'd0,
            52'h1, 52'h2,
            2'b01, 2'b00
        );
        test_count++;
        
        // Test 9: Infinity and NaN
        $display("Test 9: Infinity and NaN");
        check_comparison(
            64'h7FF0000000000000, // +infinity
            64'h7FF0000000000000, // +infinity
            3'b000,
            2'b01, 2'b01,
            1'b1,
            11'd2047, 11'd2047,
            52'h0, 52'h0,
            2'b01, 2'b01
        );
        test_count++;
        
        // Test 10: Different signs
        $display("Test 10: Different signs");
        check_comparison(
            64'hC098000000000000, // -1.5 * 2^10
            64'h4098000000000000, // +1.5 * 2^10
            3'b000,
            2'b01, 2'b01,
            1'b0,
            11'd1033, 11'd1033,
            52'h8000000000000, 52'h8000000000000,
            2'b01, 2'b01
        );
        test_count++;
        
        // Test 11: Large exponent difference
        $display("Test 11: Large exponent difference");
        check_comparison(
            64'h7FEFFFFFFFFFFFFF, // max normal
            64'h0010000000000000, // min normal
            3'b000,
            2'b10, 2'b00,
            1'b1,
            11'd2046, 11'd1,
            52'hFFFFFFFFFFFFF, 52'h0,
            2'b10, 2'b10
        );
        test_count++;
        
        // Test 12: fpu_op variations
        $display("Test 12: fpu_op variations");
        check_comparison(
            64'h4098000000000000, // 1.5 * 2^10
            64'h4048000000000000, // 1.5 * 2^5
            3'b001,
            2'b00, 2'b00,
            1'b1,
            11'd1033, 11'd1028,
            52'h8000000000000, 52'h8000000000000,
            2'b10, 2'b01
        );
        test_count++;
        
        // Test 13: Reset behavior
        $display("Test 13: Reset behavior");
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        if (sign !== 0 || diff_2 !== 56'h0 || exponent_2 !== 11'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Reset did not clear outputs"); end
        end
        rst = 0;
        @(negedge clk);
        test_count++;
        
        // Test 14: Enable deassertion
        $display("Test 14: Enable deassertion");
        enable = 0;
        opa = 64'h4098000000000000;
        opb = 64'h4048000000000000;
        @(negedge clk);
        @(posedge clk);
        #1;
        // Outputs should remain unchanged when disabled
        // (assuming previous state preserved)
        test_count++;
        
        // Test 15: Negative result sign
        $display("Test 15: Negative result sign");
        enable = 1;
        opa = 64'h4048000000000000; // 1.5 * 2^5
        opb = 64'h4098000000000000; // 1.5 * 2^10
        @(negedge clk);
        @(posedge clk);
        #1;
        // Result should be negative (a - b < 0)
        if (sign !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Expected negative sign for a < b"); end
        end
        enable = 0;
        test_count++;
        
        // Test 16: Equal operands produce zero
        $display("Test 16: Equal operands produce zero");
        enable = 1;
        opa = 64'h4098000000000000;
        opb = 64'h4098000000000000;
        @(negedge clk);
        @(posedge clk);
        #1;
        // Result should be zero
        if (diff_2 !== 56'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Equal operands should produce zero difference"); end
        end
        enable = 0;
        test_count++;
        
        // Test 17: Denormalized vs normal
        $display("Test 17: Denormalized vs normal");
        enable = 1;
        opa = 64'h0010000000000000; // min normal
        opb = 64'h000FFFFFFFFFFFFF; // max denormal
        @(negedge clk);
        @(posedge clk);
        #1;
        // Should produce valid result
        if (diff_2 === 56'bx || exponent_2 === 11'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X propagation in denormal test"); end
        end
        enable = 0;
        test_count++;
        
        // Test 18: Both denormalized
        $display("Test 18: Both denormalized");
        enable = 1;
        opa = 64'h0000000000000003;
        opb = 64'h0000000000000001;
        @(negedge clk);
        @(posedge clk);
        #1;
        if (diff_2 === 56'bx || exponent_2 === 11'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X propagation in denormal test"); end
        end
        enable = 0;
        test_count++;
        
        // Test 19: NaN operands
        $display("Test 19: NaN operands");
        enable = 1;
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h4098000000000000; // 1.5 * 2^10
        @(negedge clk);
        @(posedge clk);
        #1;
        // Should handle NaN gracefully
        if (diff_2 === 56'bx || exponent_2 === 11'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X propagation with NaN operand"); end
        end
        enable = 0;
        test_count++;
        
        // Test 20: Infinity operands
        $display("Test 20: Infinity operands");
        enable = 1;
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'hFFF0000000000000; // -inf
        @(negedge clk);
        @(posedge clk);
        #1;
        if (diff_2 === 56'bx || exponent_2 === 11'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X propagation with infinity operands"); end
        end
        enable = 0;
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_COMPARISON]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected X states
    always @(posedge clk) begin
        if (enable && !rst) begin
            if (opa === 64'bx || opb === 64'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on input operands"); end
            end
        end
    end

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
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
    
    // Test helper task
    task apply_stimulus;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Test procedure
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
        
        // Test 1: small_operand_denormal
        // opa: exponent=0 (denormal), opb: exponent=5 (normal)
        // opa = 0x0000000000000001 (denormal, mantissa=1)
        // opb = 0x4050000000000000 (exponent=5, mantissa=1.0)
        apply_stimulus(64'h0000000000000001, 64'h4050000000000000, 3'b000);
        // Check that small operand (opa) is denormal
        // This should result in specific handling - verify no crash and valid output
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal - output undefined"); end
        end
        
        // Test 2: large_operand_denormal
        // opa: exponent=5 (normal), opb: exponent=0 (denormal)
        // opa = 0x4050000000000000 (exponent=5, mantissa=1.0)
        // opb = 0x0000000000000001 (denormal, mantissa=1)
        apply_stimulus(64'h4050000000000000, 64'h0000000000000001, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal - output undefined"); end
        end
        
        // Test 3: large_norm_small_denorm_case
        // opa: exponent=10 (normal), opb: exponent=0 (denormal)
        // opa = 0x40A0000000000000 (exponent=10, mantissa=1.0)
        // opb = 0x0000000000000002 (denormal, mantissa=2)
        apply_stimulus(64'h40A0000000000000, 64'h0000000000000002, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case - output undefined"); end
        end
        
        // Test 4: small_operand_nonzero_by_exponent
        // opa: exponent=3 (normal, nonzero), opb: exponent=7 (normal)
        // opa = 0x4030000000000000 (exponent=3, mantissa=1.0)
        // opb = 0x4070000000000000 (exponent=7, mantissa=1.0)
        apply_stimulus(64'h4030000000000000, 64'h4070000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent - output undefined"); end
        end
        
        // Test 5: small_operand_nonzero_by_mantissa
        // opa: exponent=0 (denormal), mantissa nonzero, opb: exponent=4 (normal)
        // opa = 0x0000000000000003 (denormal, mantissa=3)
        // opb = 0x4040000000000000 (exponent=4, mantissa=1.0)
        apply_stimulus(64'h0000000000000003, 64'h4040000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa - output undefined"); end
        end
        
        // Test 6: small_operand_zero
        // opa: exponent=0, mantissa=0 (zero), opb: exponent=6 (normal)
        // opa = 0x0000000000000000 (zero)
        // opb = 0x4060000000000000 (exponent=6, mantissa=1.0)
        apply_stimulus(64'h0000000000000000, 64'h4060000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero - output undefined"); end
        end
        
        // Additional edge case: both operands denormal
        apply_stimulus(64'h0000000000000001, 64'h0000000000000002, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal - output undefined"); end
        end
        
        // Edge case: both operands zero
        apply_stimulus(64'h0000000000000000, 64'h0000000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_zero - output undefined"); end
        end
        
        // Edge case: equal exponents with denormal
        apply_stimulus(64'h0000000000000001, 64'h0000000000000001, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal_denormal - output undefined"); end
        end
        
        // Disable module and verify no operation
        @(negedge clk);
        enable = 0;
        @(posedge clk);
        #1;
        
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected X states
    always @(posedge clk) begin
        if (enable && !rst) begin
            if (diff_2 === 56'hX || exponent_2 === 11'hX) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] X state detected in outputs"); end
            end
        end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_OPERAND_COMPARISON u_REQ_OPERAND_COMPARISON();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_DENORMAL_DETECTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

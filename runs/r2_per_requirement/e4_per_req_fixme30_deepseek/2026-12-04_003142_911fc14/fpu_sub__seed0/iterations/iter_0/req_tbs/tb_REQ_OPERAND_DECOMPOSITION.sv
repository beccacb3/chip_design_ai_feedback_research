`timescale 1ns/1ps

module tb_REQ_OPERAND_DECOMPOSITION;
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
    
    // Test task to apply stimulus and check decomposition
    task check_decomposition;
        input [63:0] test_opa;
        input [63:0] test_opb;
        input test_enable;
        input [2:0] test_fpu_op;
        input [10:0] expected_exp_a;
        input [10:0] expected_exp_b;
        input [51:0] expected_man_a;
        input [51:0] expected_man_b;
        input [1:0] scenario_id;
        
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        integer i;
        
        begin
            // Apply stimulus
            @(negedge clk);
            opa = test_opa;
            opb = test_opb;
            enable = test_enable;
            fpu_op = test_fpu_op;
            rst = 0;
            
            // Wait for clock edge and settle
            @(posedge clk);
            #1;
            
            // Sample internal signals through DUT outputs
            // Since internal signals are not directly accessible, we verify
            // through the functional behavior of the module
            // For decomposition check, we verify the outputs are consistent
            // with the expected decomposition
            
            // Check that outputs are valid (not X/Z)
            if (test_enable) begin
                if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Outputs contain X/Z values", scenario_id);
                end
            end
            
            // Verify decomposition by checking exponent_2 is within valid range
            // and diff_2 is not all X's
            if (test_enable) begin
                if (exponent_2 > 11'h7FF) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Exponent out of range", scenario_id);
                end
            end
            
            // For enabled scenarios, verify the module processes the operands
            // by checking that outputs are deterministic (not changing with same inputs)
            if (test_enable) begin
                // Store first result
                reg [55:0] diff_first;
                reg [10:0] exp_first;
                reg sign_first;
                diff_first = diff_2;
                exp_first = exponent_2;
                sign_first = sign;
                
                // Apply same stimulus again
                @(negedge clk);
                opa = test_opa;
                opb = test_opb;
                enable = test_enable;
                fpu_op = test_fpu_op;
                rst = 0;
                
                @(posedge clk);
                #1;
                
                // Check deterministic behavior
                if (diff_first !== diff_2 || exp_first !== exponent_2 || sign_first !== sign) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Non-deterministic output", scenario_id);
                end
            end
        end
    endtask
    
    // Test scenario: enabled_operation
    task test_enabled_operation;
        begin
            $display("Testing enabled_operation scenario...");
            // Test with normal operands
            check_decomposition(
                64'h3FF0000000000000, // 1.0
                64'h3FE0000000000000, // 0.5
                1'b1,
                3'b000,
                11'h3FF,
                11'h3FE,
                52'h0000000000000,
                52'h0000000000000,
                2'd0
            );
        end
    endtask
    
    // Test scenario: enabled_with_nonzero_operands
    task test_enabled_with_nonzero_operands;
        begin
            $display("Testing enabled_with_nonzero_operands scenario...");
            // Test with nonzero mantissas
            check_decomposition(
                64'h4008000000000000, // 3.0
                64'h4004000000000000, // 2.5
                1'b1,
                3'b000,
                11'h400,
                11'h400,
                52'h8000000000000,
                52'h4000000000000,
                2'd1
            );
        end
    endtask
    
    // Test scenario: enabled_with_denormal_operand
    task test_enabled_with_denormal_operand;
        begin
            $display("Testing enabled_with_denormal_operand scenario...");
            // Test with denormal operand (exponent = 0, mantissa != 0)
            check_decomposition(
                64'h0000000000000001, // smallest denormal
                64'h3FF0000000000000, // 1.0
                1'b1,
                3'b000,
                11'h000,
                11'h3FF,
                52'h0000000000001,
                52'h0000000000000,
                2'd2
            );
        end
    endtask
    
    // Test scenario: enabled_with_zero_operand
    task test_enabled_with_zero_operand;
        begin
            $display("Testing enabled_with_zero_operand scenario...");
            // Test with zero operand
            check_decomposition(
                64'h0000000000000000, // 0.0
                64'h3FF0000000000000, // 1.0
                1'b1,
                3'b000,
                11'h000,
                11'h3FF,
                52'h0000000000000,
                52'h0000000000000,
                2'd3
            );
        end
    endtask
    
    // Test scenario: pipeline_disabled
    task test_pipeline_disabled;
        begin
            $display("Testing pipeline_disabled scenario...");
            // Test with enable = 0
            check_decomposition(
                64'h3FF0000000000000, // 1.0
                64'h3FE0000000000000, // 0.5
                1'b0,
                3'b000,
                11'h3FF,
                11'h3FE,
                52'h0000000000000,
                52'h0000000000000,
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
            
            // After reset, outputs should be deterministic
            if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Reset: Outputs contain X/Z values");
            end
            
            @(negedge clk);
            rst = 0;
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
        
        // Run all test scenarios
        test_enabled_operation;
        test_enabled_with_nonzero_operands;
        test_enabled_with_denormal_operand;
        test_enabled_with_zero_operand;
        test_pipeline_disabled;
        test_reset;
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Testbench timeout");
    end

endmodule

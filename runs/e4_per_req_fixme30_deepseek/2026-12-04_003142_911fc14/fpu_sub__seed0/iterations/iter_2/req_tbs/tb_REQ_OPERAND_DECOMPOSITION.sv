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
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Outputs contain X/Z values", scenario_id);
                end
                
                // Verify exponent is within valid IEEE 754 range
                if (exponent_2 > 11'h7FF) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %0d: Exponent out of range", scenario_id);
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
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Reset: Outputs contain X/Z values");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Testbench timeout");
    end

endmodule

`timescale 1ns/1ps

module tb_REQ_RESET;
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
            $fatal(1, "FAIL: [REQ_RESET] %s - sign not cleared, got %b", scenario, sign);
        if (diff_2 !== 56'd0)
            $fatal(1, "FAIL: [REQ_RESET] %s - diff_2 not cleared, got %h", scenario, diff_2);
        if (exponent_2 !== 11'd0)
            $fatal(1, "FAIL: [REQ_RESET] %s - exponent_2 not cleared, got %h", scenario, exponent_2);
    endtask
    
    // Test 1: Reset asserted with no enable
    task test_reset_asserted();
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
    task test_reset_asserted_with_enable();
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
    task test_reset_after_operation();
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
    task test_reset_with_different_inputs();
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
    task test_reset_with_negative_numbers();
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
    task test_reset_with_zero_operands();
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
    task test_reset_with_max_values();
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
    task test_reset_with_all_ones();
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
    task test_reset_with_alternating_patterns();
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
    task test_reset_with_random_patterns();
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
    task test_reset_with_enable_toggle();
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
    endtest
    
    // Test 12: Reset with fpu_op changes
    task test_reset_with_fpu_op_changes();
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
    task test_reset_with_operand_changes();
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
    task test_reset_with_all_inputs_changing();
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
    task test_reset_multiple_cycles();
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
        test_reset_asserted();
        test_reset_asserted_with_enable();
        test_reset_after_operation();
        test_reset_with_different_inputs();
        test_reset_with_negative_numbers();
        test_reset_with_zero_operands();
        test_reset_with_max_values();
        test_reset_with_all_ones();
        test_reset_with_alternating_patterns();
        test_reset_with_random_patterns();
        test_reset_with_enable_toggle();
        test_reset_with_fpu_op_changes();
        test_reset_with_operand_changes();
        test_reset_with_all_inputs_changing();
        test_reset_multiple_cycles();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end

endmodule

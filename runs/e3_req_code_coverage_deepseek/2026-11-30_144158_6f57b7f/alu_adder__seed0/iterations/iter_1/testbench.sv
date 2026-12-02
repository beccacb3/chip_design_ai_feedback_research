`timescale 1ns/1ps

module tb_alu_adder;
  parameter ADDER_WIDTH = 8;
  
  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic carry_in;
  logic ORsel;
  logic XORsel;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH:0] carry_out;
  logic [ADDER_WIDTH-1:0] z;
  
  // Expected values
  logic [ADDER_WIDTH-1:0] exp_xor, exp_or, exp_and, exp_z;
  logic [ADDER_WIDTH:0] exp_carry;
  
  // DUT instantiation
  alu_adder #(.ADDER_WIDTH(ADDER_WIDTH)) dut (
    .x(x),
    .y(y),
    .carry_in(carry_in),
    .ORsel(ORsel),
    .XORsel(XORsel),
    .carry_out(carry_out),
    .xor_result(xor_result),
    .or_result(or_result),
    .and_result(and_result),
    .z(z)
  );
  
  // Task to check all outputs
  task automatic check_outputs(input string test_name);
    begin
      if (and_result !== exp_and)
        $fatal(1, "[REQ_BITWISE_AND] FAIL: %s - and_result mismatch. Expected %0h, got %0h", test_name, exp_and, and_result);
      if (or_result !== exp_or)
        $fatal(1, "[REQ_BITWISE_OR] FAIL: %s - or_result mismatch. Expected %0h, got %0h", test_name, exp_or, or_result);
      if (xor_result !== exp_xor)
        $fatal(1, "[REQ_BITWISE_XOR] FAIL: %s - xor_result mismatch. Expected %0h, got %0h", test_name, exp_xor, xor_result);
      if (carry_out !== exp_carry)
        $fatal(1, "[REQ_CARRY_IN_INIT][REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: %s - carry_out mismatch. Expected %0h, got %0h", test_name, exp_carry, carry_out);
      if (z !== exp_z)
        $fatal(1, "[REQ_ADDITION_WITH_XORSEL] FAIL: %s - z mismatch. Expected %0h, got %0h", test_name, exp_z, z);
    end
  endtask
  
  // Task to compute expected values
  task automatic compute_expected();
    logic [ADDER_WIDTH-1:0] XxorY;
    logic [ADDER_WIDTH-1:0] XandY;
    logic [ADDER_WIDTH-1:0] XorY;
    begin
      exp_and = x & y;
      exp_or = x | y;
      exp_xor = x ^ y;
      XxorY = exp_xor;
      XandY = exp_and;
      XorY = exp_or;
      
      // Compute carry_out[0] using the same propagation logic as other bits
      if (ORsel)
        exp_carry[0] = XorY[0];
      else
        exp_carry[0] = XandY[0] | (XxorY[0] & carry_in);
      
      // Compute z[0] and remaining carry bits
      for (int i = 0; i < ADDER_WIDTH; i++) begin
        if (XORsel)
          exp_z[i] = XxorY[i] ^ exp_carry[i];
        else
          exp_z[i] = XxorY[i];
        
        if (i < ADDER_WIDTH-1) begin
          if (ORsel)
            exp_carry[i+1] = XorY[i+1];
          else
            exp_carry[i+1] = XandY[i+1] | (XxorY[i+1] & exp_carry[i]);
        end
      end
      
      // Set the final carry_out bit
      if (ORsel)
        exp_carry[ADDER_WIDTH] = 1'b0; // No carry out in OR mode
      else
        exp_carry[ADDER_WIDTH] = XandY[ADDER_WIDTH-1] | (XxorY[ADDER_WIDTH-1] & exp_carry[ADDER_WIDTH-1]);
    end
  endtask
  
  // Task to apply stimulus and check
  task automatic apply_and_check(input logic [ADDER_WIDTH-1:0] x_val, 
                                 input logic [ADDER_WIDTH-1:0] y_val,
                                 input logic cin_val,
                                 input logic orsel_val,
                                 input logic xorsel_val,
                                 input string test_name);
    begin
      x = x_val;
      y = y_val;
      carry_in = cin_val;
      ORsel = orsel_val;
      XORsel = xorsel_val;
      #10; // Allow combinational logic to settle
      compute_expected();
      check_outputs(test_name);
    end
  endtask
  
  initial begin
    // Test 1: [REQ_BITWISE_AND] and_operands_nonzero
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "and_operands_nonzero");
    
    // Test 2: [REQ_BITWISE_AND] and_operand_zero
    apply_and_check(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "and_operand_zero");
    
    // Test 3: [REQ_BITWISE_AND] and_all_ones
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "and_all_ones");
    
    // Test 4: [REQ_BITWISE_OR] or_operands_nonzero
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "or_operands_nonzero");
    
    // Test 5: [REQ_BITWISE_OR] or_operand_zero
    apply_and_check(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "or_operand_zero");
    
    // Test 6: [REQ_BITWISE_OR] or_all_ones
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "or_all_ones");
    
    // Test 7: [REQ_BITWISE_XOR] xor_operands_equal
    apply_and_check(8'hA5, 8'hA5, 1'b0, 1'b0, 1'b0, "xor_operands_equal");
    
    // Test 8: [REQ_BITWISE_XOR] xor_operands_different
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "xor_operands_different");
    
    // Test 9: [REQ_BITWISE_XOR] xor_operand_zero
    apply_and_check(8'hA5, 8'h00, 1'b0, 1'b0, 1'b0, "xor_operand_zero");
    
    // Test 10: [REQ_CARRY_IN_INIT] carry_in_zero (with XORsel=1 to enable carry)
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b0, 1'b1, "carry_in_zero");
    
    // Test 11: [REQ_CARRY_IN_INIT] carry_in_one (with XORsel=1 to enable carry)
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "carry_in_one");
    
    // Test 12: [REQ_ADDITION_WITH_XORSEL] xorsel_enabled
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    
    // Test 13: [REQ_ADDITION_WITH_XORSEL] xorsel_disabled
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    
    // Test 14: [REQ_ADDITION_WITH_XORSEL] xorsel_enabled_with_carry
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    
    // Test 15: [REQ_ADDITION_WITH_XORSEL] xorsel_disabled_with_carry
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    
    // Test 16: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1, "normal_carry_generate");
    
    // Test 17: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate
    apply_and_check(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1, "normal_carry_propagate");
    
    // Test 18: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "normal_carry_kill");
    
    // Test 19: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b1, 1'b1, "or_mode_nonzero");
    
    // Test 20: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b1, 1'b1, "or_mode_zero");
    
    // Test 21: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b1, 1'b1, "or_mode_without_incoming_carry");
    
    // Additional edge case: maximum values with carry
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1, "max_values_with_carry");
    
    // Additional edge case: OR mode with carry in
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1, "or_mode_with_carry");
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

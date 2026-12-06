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
      if (and_result !== exp_and) begin
        $fatal(1, "FAIL [REQ_BITWISE_AND] %s: and_result = %h, expected %h", test_name, and_result, exp_and);
      end
      if (or_result !== exp_or) begin
        $fatal(1, "FAIL [REQ_BITWISE_OR] %s: or_result = %h, expected %h", test_name, or_result, exp_or);
      end
      if (xor_result !== exp_xor) begin
        $fatal(1, "FAIL [REQ_BITWISE_XOR] %s: xor_result = %h, expected %h", test_name, xor_result, exp_xor);
      end
      if (z !== exp_z) begin
        $fatal(1, "FAIL [REQ_ADDITION_WITH_XORSEL] %s: z = %h, expected %h", test_name, z, exp_z);
      end
      if (carry_out !== exp_carry) begin
        $fatal(1, "FAIL [REQ_CARRY_IN_INIT/REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out = %h, expected %h", test_name, carry_out, exp_carry);
      end
    end
  endtask
  
  // Task to compute expected values based on DUT behavior
  task automatic compute_expected();
    begin
      logic [ADDER_WIDTH:0] carry_chain;
      
      exp_and = x & y;
      exp_or = x | y;
      exp_xor = x ^ y;
      
      // Initialize carry chain
      carry_chain[0] = carry_in;
      
      // Compute carry chain and z
      for (int i = 0; i < ADDER_WIDTH; i++) begin
        // z computation based on XORsel
        if (XORsel) begin
          exp_z[i] = exp_xor[i] ^ carry_chain[i];
        end else begin
          exp_z[i] = exp_xor[i];
        end
        
        // Carry propagation based on ORsel
        if (ORsel) begin
          // OR mode: next carry is OR of operand bits
          carry_chain[i+1] = x[i] | y[i];
        end else begin
          // Standard carry recurrence
          carry_chain[i+1] = (x[i] & y[i]) | (x[i] & carry_chain[i]) | (y[i] & carry_chain[i]);
        end
      end
      
      exp_carry = carry_chain;
    end
  endtask
  
  // Task to apply stimulus and check
  task automatic apply_and_check(input logic [ADDER_WIDTH-1:0] x_val, 
                                 input logic [ADDER_WIDTH-1:0] y_val,
                                 input logic cin,
                                 input logic orsel,
                                 input logic xorsel,
                                 input string test_name);
    begin
      x = x_val;
      y = y_val;
      carry_in = cin;
      ORsel = orsel;
      XORsel = xorsel;
      #10; // Allow combinational logic to fully settle
      compute_expected();
      check_outputs(test_name);
    end
  endtask
  
  initial begin
    // Test 1: [REQ_BITWISE_AND] and_operands_nonzero
    apply_and_check(8'h3C, 8'h5A, 1'b0, 1'b0, 1'b0, "and_operands_nonzero");
    
    // Test 2: [REQ_BITWISE_AND] and_operand_zero
    apply_and_check(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0, "and_operand_zero");
    
    // Test 3: [REQ_BITWISE_AND] and_all_ones
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "and_all_ones");
    
    // Test 4: [REQ_BITWISE_OR] or_operands_nonzero
    apply_and_check(8'h3C, 8'h5A, 1'b0, 1'b0, 1'b0, "or_operands_nonzero");
    
    // Test 5: [REQ_BITWISE_OR] or_operand_zero
    apply_and_check(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0, "or_operand_zero");
    
    // Test 6: [REQ_BITWISE_OR] or_all_ones
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "or_all_ones");
    
    // Test 7: [REQ_BITWISE_XOR] xor_operands_equal
    apply_and_check(8'hA5, 8'hA5, 1'b0, 1'b0, 1'b0, "xor_operands_equal");
    
    // Test 8: [REQ_BITWISE_XOR] xor_operands_different
    apply_and_check(8'h3C, 8'h5A, 1'b0, 1'b0, 1'b0, "xor_operands_different");
    
    // Test 9: [REQ_BITWISE_XOR] xor_operand_zero
    apply_and_check(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0, "xor_operand_zero");
    
    // Test 10: [REQ_CARRY_IN_INIT] carry_in_zero
    apply_and_check(8'h01, 8'h01, 1'b0, 1'b0, 1'b1, "carry_in_zero");
    
    // Test 11: [REQ_CARRY_IN_INIT] carry_in_one
    apply_and_check(8'h01, 8'h01, 1'b1, 1'b0, 1'b1, "carry_in_one");
    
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
    apply_and_check(8'h01, 8'h01, 1'b1, 1'b0, 1'b1, "normal_carry_propagate");
    
    // Test 18: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "normal_carry_kill");
    
    // Test 19: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero
    apply_and_check(8'h3C, 8'h5A, 1'b0, 1'b1, 1'b1, "or_mode_nonzero");
    
    // Test 20: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b1, 1'b1, "or_mode_zero");
    
    // Test 21: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b1, 1'b1, "or_mode_without_incoming_carry");
    
    // Additional edge case: maximum values with carry
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1, "max_values_with_carry");
    
    // Additional edge case: OR mode with carry
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1, "or_mode_with_carry");
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

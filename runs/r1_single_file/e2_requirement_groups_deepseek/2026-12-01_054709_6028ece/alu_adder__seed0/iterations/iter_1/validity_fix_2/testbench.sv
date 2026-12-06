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
  task check_outputs(input string test_name);
    begin
      if (and_result !== exp_and)
        $fatal(1, "FAIL [REQ_BITWISE_AND] %s: and_result = %h, expected %h", test_name, and_result, exp_and);
      if (or_result !== exp_or)
        $fatal(1, "FAIL [REQ_BITWISE_OR] %s: or_result = %h, expected %h", test_name, or_result, exp_or);
      if (xor_result !== exp_xor)
        $fatal(1, "FAIL [REQ_BITWISE_XOR] %s: xor_result = %h, expected %h", test_name, xor_result, exp_xor);
      if (z !== exp_z)
        $fatal(1, "FAIL [REQ_ADDITION_WITH_XORSEL] %s: z = %h, expected %h", test_name, z, exp_z);
      if (carry_out !== exp_carry)
        $fatal(1, "FAIL [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out = %h, expected %h", test_name, carry_out, exp_carry);
    end
  endtask
  
  // Task to compute expected values based on DUT behavior
  task compute_expected();
    begin
      exp_and = x & y;
      exp_or = x | y;
      exp_xor = x ^ y;
      
      // Compute expected z and carry_out
      exp_carry[0] = carry_in;
      for (int i = 0; i < ADDER_WIDTH; i++) begin
        // Sum bit: XOR of operand XOR and carry, gated by XORsel
        // When XORsel=1, carry propagates into sum; when XORsel=0, sum is just XOR
        if (XORsel)
          exp_z[i] = exp_xor[i] ^ exp_carry[i];
        else
          exp_z[i] = exp_xor[i];
        
        // Carry computation
        if (ORsel) begin
          // When ORsel=1, next carry equals OR of operand bits
          exp_carry[i+1] = x[i] | y[i];
        end else begin
          // Standard carry recurrence
          exp_carry[i+1] = (x[i] & y[i]) | (exp_xor[i] & exp_carry[i]);
        end
      end
    end
  endtask
  
  // Task to apply stimulus and check
  task apply_and_check(input logic [ADDER_WIDTH-1:0] x_val, y_val, input logic cin, orsel, xorsel, input string test_name);
    begin
      x = x_val;
      y = y_val;
      carry_in = cin;
      ORsel = orsel;
      XORsel = xorsel;
      #1; // Allow combinational logic to settle
      compute_expected();
      check_outputs(test_name);
    end
  endtask
  
  initial begin
    // Test 1: AND operations
    // [REQ_BITWISE_AND] and_operands_nonzero
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "and_operands_nonzero");
    // [REQ_BITWISE_AND] and_operand_zero
    apply_and_check(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "and_operand_zero");
    // [REQ_BITWISE_AND] and_all_ones
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "and_all_ones");
    
    // Test 2: OR operations
    // [REQ_BITWISE_OR] or_operands_nonzero
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "or_operands_nonzero");
    // [REQ_BITWISE_OR] or_operand_zero
    apply_and_check(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "or_operand_zero");
    // [REQ_BITWISE_OR] or_all_ones
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "or_all_ones");
    
    // Test 3: XOR operations
    // [REQ_BITWISE_XOR] xor_operands_equal
    apply_and_check(8'hA5, 8'hA5, 1'b0, 1'b0, 1'b0, "xor_operands_equal");
    // [REQ_BITWISE_XOR] xor_operands_different
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "xor_operands_different");
    // [REQ_BITWISE_XOR] xor_operand_zero
    apply_and_check(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "xor_operand_zero");
    
    // Test 4: Carry-in initialization
    // [REQ_CARRY_IN_INIT] carry_in_zero
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b0, 1'b1, "carry_in_zero");
    // [REQ_CARRY_IN_INIT] carry_in_one
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "carry_in_one");
    
    // Test 5: Addition with XORsel
    // [REQ_ADDITION_WITH_XORSEL] xorsel_enabled
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    // [REQ_ADDITION_WITH_XORSEL] xorsel_disabled
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    // [REQ_ADDITION_WITH_XORSEL] xorsel_enabled_with_carry
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    // [REQ_ADDITION_WITH_XORSEL] xorsel_disabled_with_carry
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    
    // Test 6: Carry propagation with ORsel
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate
    apply_and_check(8'hFF, 8'h01, 1'b0, 1'b0, 1'b1, "normal_carry_generate");
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate
    apply_and_check(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1, "normal_carry_propagate");
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "normal_carry_kill");
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero
    apply_and_check(8'hA5, 8'h5A, 1'b0, 1'b1, 1'b1, "or_mode_nonzero");
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b1, 1'b1, "or_mode_zero");
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b1, 1'b1, "or_mode_without_incoming_carry");
    
    // Additional edge cases
    // Test with maximum values and carry
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1, "max_values_with_carry");
    // Test with ORsel and XORsel both enabled
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1, "both_sel_enabled");
    // Test with ORsel and XORsel both disabled
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0, "both_sel_disabled");
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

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
  task check_outputs(input string test_name);
    begin
      if (and_result !== exp_and)
        $fatal(1, "[REQ_BITWISE_AND] FAIL: %s - and_result mismatch. Expected %0h, got %0h", test_name, exp_and, and_result);
      if (or_result !== exp_or)
        $fatal(1, "[REQ_BITWISE_OR] FAIL: %s - or_result mismatch. Expected %0h, got %0h", test_name, exp_or, or_result);
      if (xor_result !== exp_xor)
        $fatal(1, "[REQ_BITWISE_XOR] FAIL: %s - xor_result mismatch. Expected %0h, got %0h", test_name, exp_xor, xor_result);
      if (z !== exp_z)
        $fatal(1, "[REQ_ADDITION_WITH_XORSEL] FAIL: %s - z mismatch. Expected %0h, got %0h", test_name, exp_z, z);
      if (carry_out !== exp_carry)
        $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: %s - carry_out mismatch. Expected %0h, got %0h", test_name, exp_carry, carry_out);
      // Explicit check for carry_in initialization
      if (carry_out[0] !== carry_in)
        $fatal(1, "[REQ_CARRY_IN_INIT] FAIL: %s - carry_out[0] mismatch. Expected %0b, got %0b", test_name, carry_in, carry_out[0]);
    end
  endtask
  
  // Task to compute expected values
  task compute_expected();
    integer i;
    logic [ADDER_WIDTH:0] carry;
    begin
      // Bitwise operations
      exp_and = x & y;
      exp_or = x | y;
      exp_xor = x ^ y;
      
      // Carry chain - initialize carry[0] with carry_in
      carry[0] = carry_in;
      for (i = 0; i < ADDER_WIDTH; i++) begin
        if (ORsel) begin
          carry[i+1] = x[i] | y[i];
        end else begin
          carry[i+1] = (x[i] & y[i]) | ((x[i] | y[i]) & carry[i]);
        end
      end
      exp_carry = carry;
      
      // Sum output
      for (i = 0; i < ADDER_WIDTH; i++) begin
        if (XORsel)
          exp_z[i] = exp_xor[i] ^ carry[i];
        else
          exp_z[i] = exp_xor[i];
      end
    end
  endtask
  
  // Task to apply stimulus and check
  task apply_and_check(input string test_name);
    begin
      #1; // Allow combinational logic to settle
      compute_expected();
      check_outputs(test_name);
    end
  endtask
  
  initial begin
    // Initialize signals
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // ============ TEST GROUP: BITWISE AND ============
    // [REQ_BITWISE_AND] and_operands_nonzero
    x = 8'hA5; y = 8'h5A; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("and_operands_nonzero");
    
    // [REQ_BITWISE_AND] and_operand_zero
    x = 8'hFF; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("and_operand_zero");
    
    // [REQ_BITWISE_AND] and_all_ones
    x = 8'hFF; y = 8'hFF; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("and_all_ones");
    
    // ============ TEST GROUP: BITWISE OR ============
    // [REQ_BITWISE_OR] or_operands_nonzero
    x = 8'hA5; y = 8'h5A; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("or_operands_nonzero");
    
    // [REQ_BITWISE_OR] or_operand_zero
    x = 8'hFF; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("or_operand_zero");
    
    // [REQ_BITWISE_OR] or_all_ones
    x = 8'hFF; y = 8'hFF; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("or_all_ones");
    
    // ============ TEST GROUP: BITWISE XOR ============
    // [REQ_BITWISE_XOR] xor_operands_equal
    x = 8'hA5; y = 8'hA5; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("xor_operands_equal");
    
    // [REQ_BITWISE_XOR] xor_operands_different
    x = 8'hA5; y = 8'h5A; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("xor_operands_different");
    
    // [REQ_BITWISE_XOR] xor_operand_zero
    x = 8'hFF; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("xor_operand_zero");
    
    // ============ TEST GROUP: CARRY_IN_INIT ============
    // [REQ_CARRY_IN_INIT] carry_in_zero
    x = 8'h00; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("carry_in_zero");
    
    // [REQ_CARRY_IN_INIT] carry_in_one
    x = 8'h00; y = 8'h00; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("carry_in_one");
    
    // ============ TEST GROUP: ADDITION_WITH_XORSEL ============
    // [REQ_ADDITION_WITH_XORSEL] xorsel_enabled
    x = 8'h0F; y = 8'h01; carry_in = 0; ORsel = 0; XORsel = 1;
    apply_and_check("xorsel_enabled");
    
    // [REQ_ADDITION_WITH_XORSEL] xorsel_disabled
    x = 8'h0F; y = 8'h01; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("xorsel_disabled");
    
    // [REQ_ADDITION_WITH_XORSEL] xorsel_enabled_with_carry
    x = 8'h0F; y = 8'h01; carry_in = 1; ORsel = 0; XORsel = 1;
    apply_and_check("xorsel_enabled_with_carry");
    
    // [REQ_ADDITION_WITH_XORSEL] xorsel_disabled_with_carry
    x = 8'h0F; y = 8'h01; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("xorsel_disabled_with_carry");
    
    // ============ TEST GROUP: CARRY_PROPAGATION_WITH_ORSEL ============
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate
    x = 8'hFF; y = 8'h01; carry_in = 0; ORsel = 0; XORsel = 1;
    apply_and_check("normal_carry_generate");
    
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate
    x = 8'h0F; y = 8'h0F; carry_in = 1; ORsel = 0; XORsel = 1;
    apply_and_check("normal_carry_propagate");
    
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill
    x = 8'h00; y = 8'h00; carry_in = 1; ORsel = 0; XORsel = 1;
    apply_and_check("normal_carry_kill");
    
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero
    x = 8'hA5; y = 8'h5A; carry_in = 0; ORsel = 1; XORsel = 1;
    apply_and_check("or_mode_nonzero");
    
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero
    x = 8'h00; y = 8'h00; carry_in = 0; ORsel = 1; XORsel = 1;
    apply_and_check("or_mode_zero");
    
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry
    x = 8'h0F; y = 8'hF0; carry_in = 0; ORsel = 1; XORsel = 1;
    apply_and_check("or_mode_without_incoming_carry");
    
    // Additional edge cases
    // Test with maximum values and carry
    x = 8'hFF; y = 8'hFF; carry_in = 1; ORsel = 0; XORsel = 1;
    apply_and_check("max_values_with_carry");
    
    // Test with ORsel=1 and XORsel=0
    x = 8'hA5; y = 8'h5A; carry_in = 1; ORsel = 1; XORsel = 0;
    apply_and_check("orsel_xorsel_combination");
    
    // Test with ORsel=1, XORsel=1, and carry_in=1
    x = 8'hFF; y = 8'h00; carry_in = 1; ORsel = 1; XORsel = 1;
    apply_and_check("orsel_xorsel_carry_combination");
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

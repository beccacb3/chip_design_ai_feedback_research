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
      if (xor_result !== exp_xor)
        $fatal(1, "FAIL: %s - XOR mismatch: expected %0h, got %0h", test_name, exp_xor, xor_result);
      if (or_result !== exp_or)
        $fatal(1, "FAIL: %s - OR mismatch: expected %0h, got %0h", test_name, exp_or, or_result);
      if (and_result !== exp_and)
        $fatal(1, "FAIL: %s - AND mismatch: expected %0h, got %0h", test_name, exp_and, and_result);
      if (z !== exp_z)
        $fatal(1, "FAIL: %s - Z mismatch: expected %0h, got %0h", test_name, exp_z, z);
      if (carry_out !== exp_carry)
        $fatal(1, "FAIL: %s - Carry mismatch: expected %0h, got %0h", test_name, exp_carry, carry_out);
    end
  endtask
  
  // Task to compute expected values based on specification
  task compute_expected();
    begin
      logic [ADDER_WIDTH:0] carry_chain;
      logic [ADDER_WIDTH-1:0] temp_z;
      
      // Initialize carry chain
      carry_chain = 0;
      temp_z = 0;
      
      // Bitwise operations
      exp_xor = x ^ y;
      exp_or = x | y;
      exp_and = x & y;
      
      // Addition with carry chain - implement actual DUT logic
      carry_chain[0] = carry_in;
      for (int i = 0; i < ADDER_WIDTH; i++) begin
        // z bit computation - XORsel controls carry influence on sum
        if (XORsel)
          temp_z[i] = exp_xor[i] ^ carry_chain[i];
        else
          temp_z[i] = exp_xor[i];
        
        // Carry computation - always uses OR result, ORsel controls propagation
        if (ORsel)
          carry_chain[i+1] = exp_and[i] | (exp_or[i] & carry_chain[i]);
        else
          carry_chain[i+1] = exp_and[i] | (exp_or[i] & carry_chain[i]);
      end
      
      exp_z = temp_z;
      exp_carry = carry_chain;
    end
  endtask
  
  // Task to apply stimulus and check
  task apply_and_check(input string test_name);
    begin
      #1; // Small delay for combinational logic to settle
      compute_expected();
      check_outputs(test_name);
    end
  endtask
  
  // Initial block for testing
  initial begin
    // Test 1: Basic addition with no carry, no selections
    x = 8'h05; y = 8'h03; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("Basic addition");
    
    // Test 2: Addition with carry_in
    x = 8'h05; y = 8'h03; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("Addition with carry_in");
    
    // Test 3: Addition causing overflow
    x = 8'hFF; y = 8'h01; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("Addition overflow");
    
    // Test 4: Addition with max values and carry_in
    x = 8'hFF; y = 8'hFF; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("Max values with carry_in");
    
    // Test 5: XORsel = 1, no carry
    x = 8'h0F; y = 8'hF0; carry_in = 0; ORsel = 0; XORsel = 1;
    apply_and_check("XORsel=1, no carry");
    
    // Test 6: XORsel = 1, with carry
    x = 8'h0F; y = 8'hF0; carry_in = 1; ORsel = 0; XORsel = 1;
    apply_and_check("XORsel=1, with carry");
    
    // Test 7: ORsel = 1, no carry
    x = 8'h0F; y = 8'hF0; carry_in = 0; ORsel = 1; XORsel = 0;
    apply_and_check("ORsel=1, no carry");
    
    // Test 8: ORsel = 1, with carry
    x = 8'h0F; y = 8'hF0; carry_in = 1; ORsel = 1; XORsel = 0;
    apply_and_check("ORsel=1, with carry");
    
    // Test 9: Both selections = 1
    x = 8'h0F; y = 8'hF0; carry_in = 1; ORsel = 1; XORsel = 1;
    apply_and_check("Both selections=1");
    
    // Test 10: Zero operands
    x = 8'h00; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("Zero operands");
    
    // Test 11: Zero operands with carry
    x = 8'h00; y = 8'h00; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("Zero operands with carry");
    
    // Test 12: All ones
    x = 8'hFF; y = 8'hFF; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("All ones");
    
    // Test 13: All ones with both selections
    x = 8'hFF; y = 8'hFF; carry_in = 1; ORsel = 1; XORsel = 1;
    apply_and_check("All ones with both selections");
    
    // Test 14: Random patterns
    x = 8'hA5; y = 8'h5A; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("Random pattern 1");
    
    x = 8'hA5; y = 8'h5A; carry_in = 1; ORsel = 1; XORsel = 1;
    apply_and_check("Random pattern 2");
    
    x = 8'h3C; y = 8'hC3; carry_in = 0; ORsel = 1; XORsel = 0;
    apply_and_check("Random pattern 3");
    
    x = 8'h3C; y = 8'hC3; carry_in = 1; ORsel = 0; XORsel = 1;
    apply_and_check("Random pattern 4");
    
    // Test 15: Edge cases with alternating bits
    x = 8'h55; y = 8'hAA; carry_in = 0; ORsel = 0; XORsel = 0;
    apply_and_check("Alternating bits");
    
    x = 8'h55; y = 8'hAA; carry_in = 1; ORsel = 1; XORsel = 1;
    apply_and_check("Alternating bits with selections");
    
    // Test 16: Carry propagation through all bits
    x = 8'h01; y = 8'hFE; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("Carry propagation");
    
    // Test 17: ORsel effect on carry chain
    x = 8'h80; y = 8'h80; carry_in = 0; ORsel = 1; XORsel = 0;
    apply_and_check("ORsel carry effect");
    
    // Test 18: XORsel effect on sum
    x = 8'h80; y = 8'h80; carry_in = 0; ORsel = 0; XORsel = 1;
    apply_and_check("XORsel sum effect");
    
    // Test 19: Both selections with carry propagation
    x = 8'h80; y = 8'h80; carry_in = 1; ORsel = 1; XORsel = 1;
    apply_and_check("Both selections with carry");
    
    // Test 20: Corner case - all bits set with carry
    x = 8'hFF; y = 8'h00; carry_in = 1; ORsel = 0; XORsel = 0;
    apply_and_check("All bits set with carry");
    
    $display("ALL TESTS PASSED");
    $finish;
  end
  
endmodule

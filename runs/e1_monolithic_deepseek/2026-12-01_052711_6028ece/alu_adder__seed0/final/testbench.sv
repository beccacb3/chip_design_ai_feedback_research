`timescale 1ns/1ps

module tb_alu_adder;
  parameter ADDER_WIDTH = 8;
  
  // DUT signals
  logic [ADDER_WIDTH-1:0] x, y;
  logic carry_in, ORsel, XORsel;
  logic [ADDER_WIDTH-1:0] xor_result, or_result, and_result, z;
  logic [ADDER_WIDTH:0] carry_out;
  
  // Expected values
  logic [ADDER_WIDTH-1:0] exp_xor, exp_or, exp_and, exp_z;
  logic [ADDER_WIDTH:0] exp_carry;
  
  // DUT instantiation
  alu_adder #(.ADDER_WIDTH(ADDER_WIDTH)) dut (
    .x(x), .y(y), .carry_in(carry_in), .ORsel(ORsel), .XORsel(XORsel),
    .carry_out(carry_out), .xor_result(xor_result), .or_result(or_result),
    .and_result(and_result), .z(z)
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
      if (carry_out !== exp_carry) 
        $fatal(1, "FAIL: %s - Carry mismatch: expected %0h, got %0h", test_name, exp_carry, carry_out);
      if (z !== exp_z) 
        $fatal(1, "FAIL: %s - Z mismatch: expected %0h, got %0h", test_name, exp_z, z);
    end
  endtask
  
  // Task to compute expected values based on spec
  task compute_expected();
    integer i;
    logic [ADDER_WIDTH:0] carry;
    begin
      // Bitwise operations
      exp_xor = x ^ y;
      exp_or = x | y;
      exp_and = x & y;
      
      // Addition with carry chain - ORsel gates OR-based carry propagation
      carry[0] = carry_in;
      for (i = 0; i < ADDER_WIDTH; i++) begin
        // z[i] = XxorY[i] XOR (carry[i] & XORsel)
        exp_z[i] = exp_xor[i] ^ (carry[i] & XORsel);
        
        // Carry: AND always generates, OR generates only when ORsel=1
        carry[i+1] = exp_and[i] | (ORsel & exp_or[i] & carry[i]);
      end
      exp_carry = carry;
    end
  endtask
  
  // Test procedure
  initial begin
    // Test 1: Basic addition with no carry, no selections
    x = 8'h0A; y = 8'h05; carry_in = 0; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("Basic addition no carry");
    
    // Test 2: Addition with carry_in
    x = 8'h0A; y = 8'h05; carry_in = 1; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("Addition with carry_in");
    
    // Test 3: Addition with overflow
    x = 8'hFF; y = 8'h01; carry_in = 0; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("Addition overflow");
    
    // Test 4: XORsel=1, ORsel=0
    x = 8'h3C; y = 8'h5A; carry_in = 0; ORsel = 0; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("XORsel=1 ORsel=0");
    
    // Test 5: XORsel=0, ORsel=1
    x = 8'h3C; y = 8'h5A; carry_in = 0; ORsel = 1; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("XORsel=0 ORsel=1");
    
    // Test 6: Both selections = 1
    x = 8'h3C; y = 8'h5A; carry_in = 0; ORsel = 1; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("Both selections=1");
    
    // Test 7: All zeros
    x = 8'h00; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("All zeros");
    
    // Test 8: All ones
    x = 8'hFF; y = 8'hFF; carry_in = 1; ORsel = 1; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("All ones with carry");
    
    // Test 9: Random patterns with all control combinations
    for (int i = 0; i < 20; i++) begin
      x = $random;
      y = $random;
      carry_in = $random;
      ORsel = $random;
      XORsel = $random;
      #10;
      compute_expected();
      check_outputs($sformatf("Random test %0d", i));
    end
    
    // Test 10: Boundary values
    x = 8'h00; y = 8'hFF; carry_in = 1; ORsel = 1; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("Boundary 0x00+0xFF");
    
    x = 8'hFF; y = 8'h00; carry_in = 1; ORsel = 1; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("Boundary 0xFF+0x00");
    
    x = 8'h80; y = 8'h80; carry_in = 0; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("MSB set both");
    
    // Test 11: Carry propagation through all bits
    x = 8'hFF; y = 8'h00; carry_in = 1; ORsel = 1; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("Carry propagation");
    
    // Test 12: XORsel=1 with carry_in=1
    x = 8'h55; y = 8'hAA; carry_in = 1; ORsel = 0; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("XORsel=1 carry_in=1");
    
    // Test 13: ORsel=1 with carry_in=1
    x = 8'h55; y = 8'hAA; carry_in = 1; ORsel = 1; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("ORsel=1 carry_in=1");
    
    // Test 14: Alternating patterns
    x = 8'hAA; y = 8'h55; carry_in = 0; ORsel = 1; XORsel = 1;
    #10;
    compute_expected();
    check_outputs("Alternating patterns");
    
    // Test 15: Single bit set
    x = 8'h01; y = 8'h00; carry_in = 0; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("Single bit set");
    
    // Test 16: ORsel=0 with carry propagation through AND only
    x = 8'h80; y = 8'h80; carry_in = 1; ORsel = 0; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("AND-only carry propagation");
    
    // Test 17: ORsel=1 with carry propagation through OR
    x = 8'h80; y = 8'h80; carry_in = 1; ORsel = 1; XORsel = 0;
    #10;
    compute_expected();
    check_outputs("OR-enabled carry propagation");
    
    $display("ALL TESTS PASSED");
    $finish;
  end
  
endmodule

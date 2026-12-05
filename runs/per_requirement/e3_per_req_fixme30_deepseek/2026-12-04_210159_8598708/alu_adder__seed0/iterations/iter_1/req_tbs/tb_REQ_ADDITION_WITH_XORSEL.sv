`timescale 1ns/1ps

module tb_REQ_ADDITION_WITH_XORSEL;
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
  logic [ADDER_WIDTH-1:0] exp_xor_result;
  logic [ADDER_WIDTH-1:0] exp_or_result;
  logic [ADDER_WIDTH-1:0] exp_and_result;
  logic [ADDER_WIDTH:0] exp_carry_out;
  logic [ADDER_WIDTH-1:0] exp_z;
  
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
  task check_outputs(input string scenario);
    begin
      if (xor_result !== exp_xor_result)
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: xor_result mismatch. Expected %0h, got %0h", 
               scenario, exp_xor_result, xor_result);
      if (or_result !== exp_or_result)
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: or_result mismatch. Expected %0h, got %0h", 
               scenario, exp_or_result, or_result);
      if (and_result !== exp_and_result)
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: and_result mismatch. Expected %0h, got %0h", 
               scenario, exp_and_result, and_result);
      if (carry_out !== exp_carry_out)
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: carry_out mismatch. Expected %0h, got %0h", 
               scenario, exp_carry_out, carry_out);
      if (z !== exp_z)
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: z mismatch. Expected %0h, got %0h", 
               scenario, exp_z, z);
    end
  endtask
  
  // Task to compute expected values
  task compute_expected();
    begin
      int i;
      logic [ADDER_WIDTH:0] carry;
      
      // Bitwise operations
      exp_xor_result = x ^ y;
      exp_or_result = x | y;
      exp_and_result = x & y;
      
      // Addition with carry chain
      carry = 0;
      carry[0] = carry_in;
      
      for (i = 0; i < ADDER_WIDTH; i++) begin
        if (XORsel) begin
          exp_z[i] = exp_xor_result[i] ^ carry[i];
        end else begin
          exp_z[i] = exp_xor_result[i];
        end
        
        // Compute next carry
        if (ORsel) begin
          carry[i+1] = (exp_and_result[i]) | (exp_or_result[i] & carry[i]);
        end else begin
          carry[i+1] = (exp_and_result[i]) | (exp_xor_result[i] & carry[i]);
        end
      end
      
      exp_carry_out = carry;
    end
  endtask
  
  // Test scenarios
  initial begin
    // Test 1: xorsel_enabled - XORsel=1, no carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("xorsel_enabled");
    
    // Test 2: xorsel_disabled - XORsel=0, no carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("xorsel_disabled");
    
    // Test 3: xorsel_enabled_with_carry - XORsel=1, with carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("xorsel_enabled_with_carry");
    
    // Test 4: xorsel_disabled_with_carry - XORsel=0, with carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("xorsel_disabled_with_carry");
    
    // Additional edge cases
    // Test 5: All zeros with XORsel=1
    x = 8'h00;
    y = 8'h00;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("all_zeros_xorsel_enabled");
    
    // Test 6: All ones with XORsel=1 and carry_in
    x = 8'hFF;
    y = 8'hFF;
    carry_in = 1;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("all_ones_xorsel_enabled_carry");
    
    // Test 7: Random values with XORsel=1 and carry_in
    x = 8'h3C;
    y = 8'hC3;
    carry_in = 1;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("random_xorsel_enabled_carry");
    
    // Test 8: Random values with XORsel=0 and carry_in
    x = 8'h3C;
    y = 8'hC3;
    carry_in = 1;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("random_xorsel_disabled_carry");
    
    // Test 9: Boundary values with XORsel=1
    x = 8'h80;
    y = 8'h80;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    #10;
    compute_expected();
    check_outputs("boundary_xorsel_enabled");
    
    // Test 10: Boundary values with XORsel=0
    x = 8'h80;
    y = 8'h80;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    compute_expected();
    check_outputs("boundary_xorsel_disabled");
    
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule

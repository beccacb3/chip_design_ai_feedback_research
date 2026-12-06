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
  
  // Task to compute expected values based on DUT behavior
  task compute_expected();
    begin
      logic [ADDER_WIDTH:0] carry;
      logic [ADDER_WIDTH-1:0] XxorY, XandY, XorY;
      
      // Bitwise operations
      XxorY = x ^ y;
      XandY = x & y;
      XorY = x | y;
      
      exp_xor_result = XxorY;
      exp_or_result = XorY;
      exp_and_result = XandY;
      
      // Addition with carry chain
      carry[0] = carry_in;
      for (int i = 0; i < ADDER_WIDTH; i++) begin
        if (XORsel)
          exp_z[i] = XxorY[i] ^ carry[i];
        else
          exp_z[i] = XxorY[i];
        
        if (ORsel)
          carry[i+1] = XandY[i] | (XorY[i] & carry[i]);
        else
          carry[i+1] = XandY[i] | (XxorY[i] & carry[i]);
      end
      exp_carry_out = carry;
    end
  endtask
  
  // Task to apply stimulus and check
  task apply_and_check(input logic [ADDER_WIDTH-1:0] test_x,
                       input logic [ADDER_WIDTH-1:0] test_y,
                       input logic test_carry_in,
                       input logic test_ORsel,
                       input logic test_XORsel,
                       input string scenario);
    begin
      x = test_x;
      y = test_y;
      carry_in = test_carry_in;
      ORsel = test_ORsel;
      XORsel = test_XORsel;
      
      // Compute expected values
      compute_expected();
      
      // Wait for combinational logic to settle
      #1;
      
      // Check outputs
      check_outputs(scenario);
    end
  endtask
  
  // Test scenarios
  initial begin
    // Initialize inputs
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #1;
    
    // Scenario: xorsel_enabled
    // XORsel=1, no carry_in, various operand combinations
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    apply_and_check(8'hAA, 8'h55, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    apply_and_check(8'h80, 8'h80, 1'b0, 1'b0, 1'b1, "xorsel_enabled");
    
    // Scenario: xorsel_disabled
    // XORsel=0, no carry_in
    apply_and_check(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    apply_and_check(8'hAA, 8'h55, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    apply_and_check(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    apply_and_check(8'h80, 8'h80, 1'b0, 1'b0, 1'b0, "xorsel_disabled");
    
    // Scenario: xorsel_enabled_with_carry
    // XORsel=1, carry_in=1
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    apply_and_check(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    apply_and_check(8'h80, 8'h80, 1'b1, 1'b0, 1'b1, "xorsel_enabled_with_carry");
    
    // Scenario: xorsel_disabled_with_carry
    // XORsel=0, carry_in=1
    apply_and_check(8'h00, 8'h00, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    apply_and_check(8'hAA, 8'h55, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    apply_and_check(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    apply_and_check(8'h80, 8'h80, 1'b1, 1'b0, 1'b0, "xorsel_disabled_with_carry");
    
    // Additional edge cases with ORsel variations to ensure XORsel behavior is independent
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b1, 1'b1, "xorsel_enabled_with_orsel");
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b1, 1'b1, "xorsel_enabled_with_orsel_carry");
    apply_and_check(8'h0F, 8'hF0, 1'b0, 1'b1, 1'b0, "xorsel_disabled_with_orsel");
    apply_and_check(8'h0F, 8'hF0, 1'b1, 1'b1, 1'b0, "xorsel_disabled_with_orsel_carry");
    
    // Test all combinations of x and y for a given scenario
    for (int i = 0; i < 256; i++) begin
      for (int j = 0; j < 256; j++) begin
        apply_and_check(i[7:0], j[7:0], 1'b0, 1'b0, 1'b1, "xorsel_enabled_exhaustive");
        apply_and_check(i[7:0], j[7:0], 1'b0, 1'b0, 1'b0, "xorsel_disabled_exhaustive");
        apply_and_check(i[7:0], j[7:0], 1'b1, 1'b0, 1'b1, "xorsel_enabled_carry_exhaustive");
        apply_and_check(i[7:0], j[7:0], 1'b1, 1'b0, 1'b0, "xorsel_disabled_carry_exhaustive");
      end
    end
    
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule

`timescale 1ns/1ps

module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;
  parameter W = 8;
  
  // DUT signals
  logic [W-1:0] x;
  logic [W-1:0] y;
  logic carry_in;
  logic ORsel;
  logic XORsel;
  logic [W-1:0] xor_result;
  logic [W-1:0] or_result;
  logic [W-1:0] and_result;
  logic [W:0] carry_out;
  logic [W-1:0] z;
  
  // DUT instantiation
  alu_adder #(.ADDER_WIDTH(W)) dut (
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
  
  // Test task to check carry propagation
  task check_carry;
    input [W-1:0] test_x;
    input [W-1:0] test_y;
    input test_carry_in;
    input test_ORsel;
    input test_XORsel;
    input string scenario;
    
    // Expected values
    logic [W-1:0] exp_xor, exp_or, exp_and;
    logic [W:0] exp_carry;
    logic [W-1:0] exp_z;
    
    begin
      // Drive inputs
      x = test_x;
      y = test_y;
      carry_in = test_carry_in;
      ORsel = test_ORsel;
      XORsel = test_XORsel;
      
      // Wait for combinational logic to settle
      #1;
      
      // Compute expected values
      exp_xor = test_x ^ test_y;
      exp_or = test_x | test_y;
      exp_and = test_x & test_y;
      
      // Compute expected carry chain
      exp_carry[0] = test_carry_in;
      for (int i = 0; i < W; i++) begin
        if (test_ORsel) begin
          exp_carry[i+1] = test_x[i] | test_y[i];
        end else begin
          exp_carry[i+1] = (test_x[i] & test_y[i]) | 
                          ((test_x[i] | test_y[i]) & exp_carry[i]);
        end
      end
      
      // Compute expected z
      for (int i = 0; i < W; i++) begin
        if (test_XORsel) begin
          exp_z[i] = exp_xor[i] ^ exp_carry[i];
        end else begin
          exp_z[i] = exp_xor[i];
        end
      end
      
      // Check outputs
      if (xor_result !== exp_xor)
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: xor_result mismatch. Expected %h, got %h", scenario, exp_xor, xor_result);
      
      if (or_result !== exp_or)
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: or_result mismatch. Expected %h, got %h", scenario, exp_or, or_result);
      
      if (and_result !== exp_and)
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: and_result mismatch. Expected %h, got %h", scenario, exp_and, and_result);
      
      if (carry_out !== exp_carry)
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out mismatch. Expected %h, got %h", scenario, exp_carry, carry_out);
      
      if (z !== exp_z)
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: z mismatch. Expected %h, got %h", scenario, exp_z, z);
    end
  endtask
  
  initial begin
    // Test 1: normal_carry_generate (ORsel=0, both bits 1)
    check_carry(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "normal_carry_generate");
    
    // Test 2: normal_carry_propagate (ORsel=0, one bit 1, carry_in=1)
    check_carry(8'hAA, 8'h55, 1'b1, 1'b0, 1'b0, "normal_carry_propagate");
    
    // Test 3: normal_carry_kill (ORsel=0, both bits 0)
    check_carry(8'h00, 8'h00, 1'b1, 1'b0, 1'b0, "normal_carry_kill");
    
    // Test 4: or_mode_nonzero (ORsel=1, both bits 1)
    check_carry(8'hFF, 8'hFF, 1'b0, 1'b1, 1'b0, "or_mode_nonzero");
    
    // Test 5: or_mode_zero (ORsel=1, both bits 0)
    check_carry(8'h00, 8'h00, 1'b1, 1'b1, 1'b0, "or_mode_zero");
    
    // Test 6: or_mode_without_incoming_carry (ORsel=1, carry_in=0)
    check_carry(8'h0F, 8'hF0, 1'b0, 1'b1, 1'b0, "or_mode_without_incoming_carry");
    
    // Additional edge cases
    // Test with XORsel=1 to verify z computation
    check_carry(8'hA5, 8'h5A, 1'b1, 1'b0, 1'b1, "xorsel_enabled_normal");
    check_carry(8'hA5, 8'h5A, 1'b1, 1'b1, 1'b1, "xorsel_enabled_or_mode");
    
    // Test with mixed bits for carry propagation
    check_carry(8'h01, 8'h01, 1'b0, 1'b0, 1'b0, "mixed_bits_generate");
    check_carry(8'h01, 8'h00, 1'b1, 1'b0, 1'b0, "mixed_bits_propagate");
    check_carry(8'h00, 8'h01, 1'b1, 1'b0, 1'b0, "mixed_bits_propagate2");
    
    // Test with random patterns
    check_carry(8'h3C, 8'hC3, 1'b0, 1'b0, 1'b0, "random_pattern1");
    check_carry(8'h3C, 8'hC3, 1'b1, 1'b0, 1'b0, "random_pattern2");
    check_carry(8'h3C, 8'hC3, 1'b0, 1'b1, 1'b0, "random_pattern3");
    check_carry(8'h3C, 8'hC3, 1'b1, 1'b1, 1'b0, "random_pattern4");
    
    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end
  
endmodule

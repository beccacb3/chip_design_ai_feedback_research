module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;
  parameter WIDTH = 8;
  
  logic [WIDTH-1:0] x, y;
  logic carry_in, ORsel, XORsel;
  logic [WIDTH-1:0] xor_result, or_result, and_result;
  logic [WIDTH:0] carry_out;
  logic [WIDTH-1:0] z;
  
  alu_adder #(.ADDER_WIDTH(WIDTH)) dut (
    .x(x), .y(y), .carry_in(carry_in), .ORsel(ORsel), .XORsel(XORsel),
    .carry_out(carry_out), .xor_result(xor_result), .or_result(or_result),
    .and_result(and_result), .z(z)
  );
  
  // Task to check carry propagation
  task check_carry;
    input [WIDTH-1:0] x_val, y_val;
    input cin_val;
    input orsel_val;
    input [WIDTH:0] expected_carry;
    input string scenario;
    begin
      x = x_val;
      y = y_val;
      carry_in = cin_val;
      ORsel = orsel_val;
      XORsel = 0; // Not relevant for carry checks
      #1;
      if (carry_out !== expected_carry) begin
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out=%0h, expected=%0h", scenario, carry_out, expected_carry);
      end
    end
  endtask
  
  // Task to compute expected carry for ORsel=0 (standard recurrence)
  function automatic [WIDTH:0] compute_carry_normal;
    input [WIDTH-1:0] x_val, y_val;
    input cin_val;
    logic [WIDTH:0] carry;
    begin
      carry[0] = cin_val;
      for (int i = 0; i < WIDTH; i++) begin
        carry[i+1] = (x_val[i] & y_val[i]) | ((x_val[i] | y_val[i]) & carry[i]);
      end
      compute_carry_normal = carry;
    end
  endfunction
  
  // Task to compute expected carry for ORsel=1 (next carry = OR of operand bits)
  function automatic [WIDTH:0] compute_carry_or_mode;
    input [WIDTH-1:0] x_val, y_val;
    input cin_val;
    logic [WIDTH:0] carry;
    begin
      carry[0] = cin_val;
      for (int i = 0; i < WIDTH; i++) begin
        carry[i+1] = x_val[i] | y_val[i];
      end
      compute_carry_or_mode = carry;
    end
  endfunction
  
  initial begin
    // Test 1: normal_carry_generate - both bits 1, ORsel=0
    x = 8'b00000011; y = 8'b00000011; carry_in = 0; ORsel = 0;
    check_carry(8'b00000011, 8'b00000011, 0, 0, compute_carry_normal(8'b00000011, 8'b00000011, 0), "normal_carry_generate");
    
    // Test 2: normal_carry_propagate - one bit 1, one bit 0, carry_in=1, ORsel=0
    check_carry(8'b00000001, 8'b00000010, 1, 0, compute_carry_normal(8'b00000001, 8'b00000010, 1), "normal_carry_propagate");
    
    // Test 3: normal_carry_kill - both bits 0, carry_in=1, ORsel=0
    check_carry(8'b00000000, 8'b00000000, 1, 0, compute_carry_normal(8'b00000000, 8'b00000000, 1), "normal_carry_kill");
    
    // Test 4: or_mode_nonzero - ORsel=1, operands with some bits set
    check_carry(8'b10101010, 8'b01010101, 0, 1, compute_carry_or_mode(8'b10101010, 8'b01010101, 0), "or_mode_nonzero");
    
    // Test 5: or_mode_zero - ORsel=1, operands all zero
    check_carry(8'b00000000, 8'b00000000, 1, 1, compute_carry_or_mode(8'b00000000, 8'b00000000, 1), "or_mode_zero");
    
    // Test 6: or_mode_without_incoming_carry - ORsel=1, carry_in=0, operands with bits set
    check_carry(8'b11110000, 8'b00001111, 0, 1, compute_carry_or_mode(8'b11110000, 8'b00001111, 0), "or_mode_without_incoming_carry");
    
    // Additional edge cases
    // Test 7: All bits set, ORsel=0, carry_in=1
    check_carry(8'b11111111, 8'b11111111, 1, 0, compute_carry_normal(8'b11111111, 8'b11111111, 1), "all_ones_normal");
    
    // Test 8: All bits set, ORsel=1, carry_in=0
    check_carry(8'b11111111, 8'b11111111, 0, 1, compute_carry_or_mode(8'b11111111, 8'b11111111, 0), "all_ones_or_mode");
    
    // Test 9: Alternating bits, ORsel=0, carry_in=0
    check_carry(8'b10101010, 8'b01010101, 0, 0, compute_carry_normal(8'b10101010, 8'b01010101, 0), "alternating_normal");
    
    // Test 10: Alternating bits, ORsel=1, carry_in=1
    check_carry(8'b10101010, 8'b01010101, 1, 1, compute_carry_or_mode(8'b10101010, 8'b01010101, 1), "alternating_or_mode");
    
    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end
  
endmodule

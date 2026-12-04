module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;
  parameter W = 8;
  
  logic [W-1:0] x, y;
  logic carry_in, ORsel, XORsel;
  logic [W-1:0] xor_result, or_result, and_result;
  logic [W:0] carry_out;
  logic [W-1:0] z;
  
  alu_adder #(.ADDER_WIDTH(W)) dut (
    .x(x), .y(y), .carry_in(carry_in), .ORsel(ORsel), .XORsel(XORsel),
    .carry_out(carry_out), .xor_result(xor_result), .or_result(or_result),
    .and_result(and_result), .z(z)
  );
  
  // Task to check carry propagation
  task check_carry;
    input [W-1:0] x_val, y_val;
    input cin_val, orsel_val;
    input [W:0] expected_carry;
    input string scenario;
    begin
      x = x_val;
      y = y_val;
      carry_in = cin_val;
      ORsel = orsel_val;
      XORsel = 0; // Not relevant for carry checks
      #1;
      if (carry_out !== expected_carry) begin
        $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out=%h, expected=%h", scenario, carry_out, expected_carry);
      end
    end
  endtask
  
  // Task to compute expected carry for ORsel=0 (standard recurrence)
  function automatic [W:0] compute_std_carry;
    input [W-1:0] x_val, y_val;
    input cin_val;
    logic [W:0] c;
    begin
      c[0] = cin_val;
      for (int i = 0; i < W; i++) begin
        c[i+1] = (x_val[i] & y_val[i]) | ((x_val[i] | y_val[i]) & c[i]);
      end
      compute_std_carry = c;
    end
  endfunction
  
  // Task to compute expected carry for ORsel=1 (next carry = OR of operand bits)
  function automatic [W:0] compute_or_carry;
    input [W-1:0] x_val, y_val;
    input cin_val;
    logic [W:0] c;
    begin
      c[0] = cin_val;
      for (int i = 0; i < W; i++) begin
        c[i+1] = x_val[i] | y_val[i];
      end
      compute_or_carry = c;
    end
  endfunction
  
  initial begin
    // Test 1: normal_carry_generate (x=1, y=1, cin=0, ORsel=0)
    check_carry(8'h01, 8'h01, 1'b0, 1'b0, compute_std_carry(8'h01, 8'h01, 1'b0), "normal_carry_generate");
    
    // Test 2: normal_carry_propagate (x=1, y=0, cin=1, ORsel=0)
    check_carry(8'h01, 8'h00, 1'b1, 1'b0, compute_std_carry(8'h01, 8'h00, 1'b1), "normal_carry_propagate");
    
    // Test 3: normal_carry_kill (x=0, y=0, cin=1, ORsel=0)
    check_carry(8'h00, 8'h00, 1'b1, 1'b0, compute_std_carry(8'h00, 8'h00, 1'b1), "normal_carry_kill");
    
    // Test 4: or_mode_nonzero (x=0xAA, y=0x55, cin=0, ORsel=1)
    check_carry(8'hAA, 8'h55, 1'b0, 1'b1, compute_or_carry(8'hAA, 8'h55, 1'b0), "or_mode_nonzero");
    
    // Test 5: or_mode_zero (x=0, y=0, cin=1, ORsel=1)
    check_carry(8'h00, 8'h00, 1'b1, 1'b1, compute_or_carry(8'h00, 8'h00, 1'b1), "or_mode_zero");
    
    // Test 6: or_mode_without_incoming_carry (x=0x0F, y=0xF0, cin=0, ORsel=1)
    check_carry(8'h0F, 8'hF0, 1'b0, 1'b1, compute_or_carry(8'h0F, 8'hF0, 1'b0), "or_mode_without_incoming_carry");
    
    // Additional edge cases
    // All bits generate carry with ORsel=0
    check_carry(8'hFF, 8'hFF, 1'b0, 1'b0, compute_std_carry(8'hFF, 8'hFF, 1'b0), "all_generate");
    
    // All bits propagate with ORsel=0
    check_carry(8'hAA, 8'h55, 1'b1, 1'b0, compute_std_carry(8'hAA, 8'h55, 1'b1), "all_propagate");
    
    // ORsel=1 with all bits set
    check_carry(8'hFF, 8'hFF, 1'b1, 1'b1, compute_or_carry(8'hFF, 8'hFF, 1'b1), "or_all_set");
    
    // ORsel=1 with mixed bits
    check_carry(8'hF0, 8'h0F, 1'b1, 1'b1, compute_or_carry(8'hF0, 8'h0F, 1'b1), "or_mixed");
    
    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end

endmodule

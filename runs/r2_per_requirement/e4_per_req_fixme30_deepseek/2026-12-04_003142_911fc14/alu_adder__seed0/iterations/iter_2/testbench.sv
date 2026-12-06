`timescale 1ns/1ps

// ===== Requirement Group: REQ_BITWISE_AND =====
module tb_REQ_BITWISE_AND;
    reg __req_done = 1'b0;
  parameter ADDER_WIDTH = 8;
  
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
  
  // Task to check and_result
  task check_and_result(input [ADDER_WIDTH-1:0] expected, input string scenario);
    begin
      #1; // Small delay for combinational logic to settle
      if (and_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result = %0h, expected %0h", scenario, and_result, expected); end
      end
    end
  endtask
  
  initial begin
    // Initialize inputs
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Scenario: and_operands_nonzero
    // Test with various non-zero operands
    x = 8'hA5; y = 8'h5A;
    check_and_result(8'h00, "and_operands_nonzero (A5 & 5A)");
    
    x = 8'hFF; y = 8'h0F;
    check_and_result(8'h0F, "and_operands_nonzero (FF & 0F)");
    
    x = 8'hF0; y = 8'hFF;
    check_and_result(8'hF0, "and_operands_nonzero (F0 & FF)");
    
    x = 8'h3C; y = 8'hC3;
    check_and_result(8'h00, "and_operands_nonzero (3C & C3)");
    
    x = 8'hAA; y = 8'hAA;
    check_and_result(8'hAA, "and_operands_nonzero (AA & AA)");
    
    // Scenario: and_operand_zero
    // Test with one operand being zero
    x = 8'h00; y = 8'hFF;
    check_and_result(8'h00, "and_operand_zero (00 & FF)");
    
    x = 8'hFF; y = 8'h00;
    check_and_result(8'h00, "and_operand_zero (FF & 00)");
    
    x = 8'h00; y = 8'h00;
    check_and_result(8'h00, "and_operand_zero (00 & 00)");
    
    x = 8'hA5; y = 8'h00;
    check_and_result(8'h00, "and_operand_zero (A5 & 00)");
    
    // Scenario: and_all_ones
    // Test with all ones operands
    x = 8'hFF; y = 8'hFF;
    check_and_result(8'hFF, "and_all_ones (FF & FF)");
    
    // Additional edge cases
    x = 8'h01; y = 8'h01;
    check_and_result(8'h01, "and_single_bit (01 & 01)");
    
    x = 8'h80; y = 8'h80;
    check_and_result(8'h80, "and_msb (80 & 80)");
    
    x = 8'h55; y = 8'hAA;
    check_and_result(8'h00, "and_complement (55 & AA)");
    
    // Test with different control signals to ensure and_result is independent
    x = 8'hA5; y = 8'h5A;
    carry_in = 1;
    ORsel = 1;
    XORsel = 1;
    check_and_result(8'h00, "and_operands_nonzero with control signals (A5 & 5A)");
    
    x = 8'hFF; y = 8'hFF;
    check_and_result(8'hFF, "and_all_ones with control signals (FF & FF)");
    
    // Test with different ADDER_WIDTH values would require re-instantiation,
    // but for this testbench we use the default 8-bit width
    
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;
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
  logic [ADDER_WIDTH:0]   carry_out;
  logic [ADDER_WIDTH-1:0] z;
  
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
  
  // Task to check OR result
  task check_or_result;
    input [ADDER_WIDTH-1:0] expected;
    input string scenario;
    begin
      #1; // Allow combinational logic to settle
      if (or_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: Expected or_result = %0h, got %0h (x=%0h, y=%0h)", 
               scenario, expected, or_result, x, y); end
      end
    end
  endtask
  
  // Test procedure
  initial begin
    // Initialize inputs
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Scenario: or_operands_nonzero
    // Test with various non-zero operand combinations
    x = 8'hA5;
    y = 8'h5A;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'hF0;
    y = 8'h0F;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'hAA;
    y = 8'h55;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'h12;
    y = 8'h34;
    check_or_result(8'h36, "or_operands_nonzero");
    
    x = 8'h80;
    y = 8'h01;
    check_or_result(8'h81, "or_operands_nonzero");
    
    // Scenario: or_operand_zero
    // Test with one operand being zero
    x = 8'h00;
    y = 8'hFF;
    check_or_result(8'hFF, "or_operand_zero");
    
    x = 8'hFF;
    y = 8'h00;
    check_or_result(8'hFF, "or_operand_zero");
    
    x = 8'h00;
    y = 8'h00;
    check_or_result(8'h00, "or_operand_zero");
    
    x = 8'h00;
    y = 8'hA5;
    check_or_result(8'hA5, "or_operand_zero");
    
    x = 8'h5A;
    y = 8'h00;
    check_or_result(8'h5A, "or_operand_zero");
    
    // Scenario: or_all_ones
    // Test with all ones in one or both operands
    x = 8'hFF;
    y = 8'hFF;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'hFF;
    y = 8'h00;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'h00;
    y = 8'hFF;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'hFF;
    y = 8'hA5;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'h5A;
    y = 8'hFF;
    check_or_result(8'hFF, "or_all_ones");
    
    // Additional random-like tests to ensure combinational behavior
    x = 8'h3C;
    y = 8'hC3;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'h0F;
    y = 8'hF0;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'h55;
    y = 8'hAA;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'h01;
    y = 8'h80;
    check_or_result(8'h81, "or_operands_nonzero");
    
    // Verify combinational update when x changes
    x = 8'h00;
    y = 8'h00;
    #1;
    if (or_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = 00, got %0h", or_result); end
    end
    
    x = 8'hFF;
    #1;
    if (or_result !== 8'hFF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = FF, got %0h", or_result); end
    end
    
    // Verify combinational update when y changes
    x = 8'h00;
    y = 8'h00;
    #1;
    if (or_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = 00, got %0h", or_result); end
    end
    
    y = 8'hFF;
    #1;
    if (or_result !== 8'hFF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = FF, got %0h", or_result); end
    end
    
    // Test with control signals set (should not affect OR result)
    ORsel = 1;
    XORsel = 1;
    x = 8'hA5;
    y = 8'h5A;
    check_or_result(8'hFF, "or_operands_nonzero with control signals");
    
    x = 8'h12;
    y = 8'h34;
    check_or_result(8'h36, "or_operands_nonzero with control signals");
    
    x = 8'h00;
    y = 8'h00;
    check_or_result(8'h00, "or_operand_zero with control signals");
    
    // Test with carry_in set (should not affect OR result)
    carry_in = 1;
    x = 8'hA5;
    y = 8'h5A;
    check_or_result(8'hFF, "or_operands_nonzero with carry_in");
    
    x = 8'h00;
    y = 8'h00;
    check_or_result(8'h00, "or_operand_zero with carry_in");
    
    $display("PASS: [REQ_BITWISE_OR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_XOR =====
module tb_REQ_BITWISE_XOR;
    reg __req_done = 1'b0;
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
  
  // Test task to check xor_result
  task check_xor_result;
    input [ADDER_WIDTH-1:0] expected;
    input string scenario;
    begin
      #1; // Allow combinational logic to settle
      if (xor_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %0h, expected %0h", scenario, xor_result, expected); end
      end
    end
  endtask
  
  // Test procedure
  initial begin
    // Initialize inputs
    x = 0;
    y = 0;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Scenario: xor_operands_equal
    // Test with equal operands (result should be 0)
    x = 8'hA5;
    y = 8'hA5;
    check_xor_result(8'h00, "xor_operands_equal");
    
    x = 8'hFF;
    y = 8'hFF;
    check_xor_result(8'h00, "xor_operands_equal");
    
    x = 8'h00;
    y = 8'h00;
    check_xor_result(8'h00, "xor_operands_equal");
    
    // Scenario: xor_operands_different
    // Test with different operands
    x = 8'hF0;
    y = 8'h0F;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'hAA;
    y = 8'h55;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'h12;
    y = 8'h34;
    check_xor_result(8'h26, "xor_operands_different");
    
    x = 8'h80;
    y = 8'h01;
    check_xor_result(8'h81, "xor_operands_different");
    
    // Scenario: xor_operand_zero
    // Test with one operand zero (result should be the other operand)
    x = 8'h00;
    y = 8'hA5;
    check_xor_result(8'hA5, "xor_operand_zero");
    
    x = 8'h5A;
    y = 8'h00;
    check_xor_result(8'h5A, "xor_operand_zero");
    
    x = 8'h00;
    y = 8'hFF;
    check_xor_result(8'hFF, "xor_operand_zero");
    
    x = 8'h00;
    y = 8'h00;
    check_xor_result(8'h00, "xor_operand_zero");
    
    // Test with different control signals to ensure xor_result is independent
    // of carry_in, ORsel, and XORsel
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    ORsel = 1;
    XORsel = 1;
    check_xor_result(8'hFF, "xor_operands_different_with_controls");
    
    x = 8'h00;
    y = 8'hFF;
    carry_in = 0;
    ORsel = 0;
    XORsel = 1;
    check_xor_result(8'hFF, "xor_operand_zero_with_controls");
    
    // Test all possible bit patterns for a smaller width to ensure completeness
    // Using 4-bit patterns for exhaustive check
    for (int i = 0; i < 16; i++) begin
      for (int j = 0; j < 16; j++) begin
        x = i[3:0];
        y = j[3:0];
        #1;
        if (xor_result !== (x ^ y)) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] exhaustive check: x=%0h, y=%0h, xor_result=%0h, expected %0h", x, y, xor_result, (x ^ y)); end
        end
      end
    end
    
    $display("PASS: [REQ_BITWISE_XOR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_CARRY_PROPAGATION_WITH_ORSEL =====
module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out=%h, expected=%h", scenario, carry_out, expected_carry); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();
    tb_REQ_CARRY_PROPAGATION_WITH_ORSEL u_REQ_CARRY_PROPAGATION_WITH_ORSEL();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done && u_REQ_CARRY_PROPAGATION_WITH_ORSEL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

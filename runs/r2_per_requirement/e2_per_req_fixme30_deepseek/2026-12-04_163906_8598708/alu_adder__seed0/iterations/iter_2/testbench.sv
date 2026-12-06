`timescale 1ns/1ps

// ===== Requirement Group: REQ_BITWISE_AND =====
module tb_REQ_BITWISE_AND;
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
  
  // Task to check and_result
  task check_and_result(input [ADDER_WIDTH-1:0] expected, input string scenario);
    begin
      #1; // Small delay for combinational logic to settle
      if (and_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: Expected and_result = %0h, got %0h (x=%0h, y=%0h)", 
               scenario, expected, and_result, x, y); end
      end
    end
  endtask
  
  // Test procedure
  initial begin
    // Initialize control signals (not relevant for AND test)
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Scenario: and_operands_nonzero
    // Test with various non-zero operand combinations
    x = 8'hFF; y = 8'h0F;
    check_and_result(8'h0F, "and_operands_nonzero");
    
    x = 8'hA5; y = 8'h5A;
    check_and_result(8'h00, "and_operands_nonzero");
    
    x = 8'hF0; y = 8'hF0;
    check_and_result(8'hF0, "and_operands_nonzero");
    
    x = 8'h0F; y = 8'hF0;
    check_and_result(8'h00, "and_operands_nonzero");
    
    x = 8'hAA; y = 8'h55;
    check_and_result(8'h00, "and_operands_nonzero");
    
    x = 8'hFF; y = 8'hFF;
    check_and_result(8'hFF, "and_operands_nonzero");
    
    x = 8'h80; y = 8'h80;
    check_and_result(8'h80, "and_operands_nonzero");
    
    x = 8'h01; y = 8'h01;
    check_and_result(8'h01, "and_operands_nonzero");
    
    // Scenario: and_operand_zero
    // Test with one operand being zero
    x = 8'h00; y = 8'hFF;
    check_and_result(8'h00, "and_operand_zero");
    
    x = 8'hFF; y = 8'h00;
    check_and_result(8'h00, "and_operand_zero");
    
    x = 8'h00; y = 8'h00;
    check_and_result(8'h00, "and_operand_zero");
    
    x = 8'hA5; y = 8'h00;
    check_and_result(8'h00, "and_operand_zero");
    
    x = 8'h00; y = 8'h5A;
    check_and_result(8'h00, "and_operand_zero");
    
    // Scenario: and_all_ones
    // Test with all ones operands
    x = 8'hFF; y = 8'hFF;
    check_and_result(8'hFF, "and_all_ones");
    
    // Additional edge cases
    // Single bit set
    x = 8'h01; y = 8'hFF;
    check_and_result(8'h01, "and_single_bit");
    
    x = 8'h80; y = 8'hFF;
    check_and_result(8'h80, "and_single_bit");
    
    // Alternating patterns
    x = 8'hAA; y = 8'hAA;
    check_and_result(8'hAA, "and_alternating");
    
    x = 8'h55; y = 8'h55;
    check_and_result(8'h55, "and_alternating");
    
    // Random-like patterns
    x = 8'h3C; y = 8'hC3;
    check_and_result(8'h00, "and_mixed");
    
    x = 8'h7E; y = 8'hE7;
    check_and_result(8'h66, "and_mixed");
    
    // Verify combinational behavior - change x and y simultaneously
    x = 8'hFF; y = 8'h00;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] combinational update: Expected and_result = 00, got %0h", and_result); end
    end
    
    x = 8'h00; y = 8'hFF;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] combinational update: Expected and_result = 00, got %0h", and_result); end
    end
    
    x = 8'hFF; y = 8'hFF;
    #1;
    if (and_result !== 8'hFF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] combinational update: Expected and_result = FF, got %0h", and_result); end
    end
    
    // Verify that and_result is independent of control signals
    // Change control signals and verify and_result doesn't change
    x = 8'hA5; y = 8'h5A;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] control independence: Expected and_result = 00, got %0h", and_result); end
    end
    
    carry_in = 1;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] carry_in independence: Expected and_result = 00, got %0h", and_result); end
    end
    
    ORsel = 1;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] ORsel independence: Expected and_result = 00, got %0h", and_result); end
    end
    
    XORsel = 1;
    #1;
    if (and_result !== 8'h00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] XORsel independence: Expected and_result = 00, got %0h", and_result); end
    end
    
    // Reset control signals
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Final comprehensive check with all combinations
    for (int i = 0; i < 256; i++) begin
      for (int j = 0; j < 256; j++) begin
        x = i[7:0];
        y = j[7:0];
        #1;
        if (and_result !== (x & y)) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] exhaustive check: x=%0h, y=%0h, expected=%0h, got=%0h", 
                 x, y, (x & y), and_result); end
        end
      end
    end
    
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
  
  // Task to check or_result
  task check_or_result(input [ADDER_WIDTH-1:0] expected, input string scenario);
    begin
      #1; // Allow combinational logic to settle
      if (or_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: or_result = %0h, expected %0h (x=%0h, y=%0h)", 
               scenario, or_result, expected, x, y); end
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
    x = 8'hA5; y = 8'h5A;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'hF0; y = 8'h0F;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'hAA; y = 8'h55;
    check_or_result(8'hFF, "or_operands_nonzero");
    
    x = 8'h12; y = 8'h34;
    check_or_result(8'h36, "or_operands_nonzero");
    
    x = 8'h80; y = 8'h01;
    check_or_result(8'h81, "or_operands_nonzero");
    
    // Scenario: or_operand_zero
    // Test with one operand zero
    x = 8'h00; y = 8'hFF;
    check_or_result(8'hFF, "or_operand_zero");
    
    x = 8'hFF; y = 8'h00;
    check_or_result(8'hFF, "or_operand_zero");
    
    x = 8'h00; y = 8'hA5;
    check_or_result(8'hA5, "or_operand_zero");
    
    x = 8'h5A; y = 8'h00;
    check_or_result(8'h5A, "or_operand_zero");
    
    x = 8'h00; y = 8'h00;
    check_or_result(8'h00, "or_operand_zero");
    
    // Scenario: or_all_ones
    // Test with all ones in various positions
    x = 8'hFF; y = 8'hFF;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'hFF; y = 8'h00;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'h00; y = 8'hFF;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'hFF; y = 8'hA5;
    check_or_result(8'hFF, "or_all_ones");
    
    x = 8'hA5; y = 8'hFF;
    check_or_result(8'hFF, "or_all_ones");
    
    // Test with different ADDER_WIDTH values using local parameter
    // Note: DUT is instantiated with ADDER_WIDTH=8, so we test within that width
    
    // Additional edge cases
    x = 8'h01; y = 8'h80;
    check_or_result(8'h81, "or_edge_cases");
    
    x = 8'h7F; y = 8'h80;
    check_or_result(8'hFF, "or_edge_cases");
    
    x = 8'h55; y = 8'hAA;
    check_or_result(8'hFF, "or_edge_cases");
    
    // Verify combinational behavior - change x and y simultaneously
    x = 8'h0F; y = 8'hF0;
    #1;
    if (or_result !== 8'hFF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: or_result = %0h, expected %0h", 
             or_result, 8'hFF); end
    end
    
    // Verify that or_result updates when only x changes
    x = 8'h3C; y = 8'hC3;
    #1;
    if (or_result !== 8'hFF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] x-only update: or_result = %0h, expected %0h", 
             or_result, 8'hFF); end
    end
    
    // Verify that or_result updates when only y changes
    x = 8'h3C; y = 8'h00;
    #1;
    if (or_result !== 8'h3C) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] y-only update: or_result = %0h, expected %0h", 
             or_result, 8'h3C); end
    end
    
    // Test with random values
    for (int i = 0; i < 20; i++) begin
      x = $urandom & 8'hFF;
      y = $urandom & 8'hFF;
      check_or_result(x | y, "random_values");
    end
    
    // All checks passed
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
  
  // Task to check xor_result
  task check_xor_result(input [ADDER_WIDTH-1:0] expected, input string scenario);
    begin
      if (xor_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %0h, expected %0h", scenario, xor_result, expected); end
      end
    end
  endtask
  
  // Test scenarios
  initial begin
    // Initialize control signals (not relevant for XOR test)
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    
    // Scenario: xor_operands_equal
    x = 8'hA5;
    y = 8'hA5;
    #1;
    check_xor_result(8'h00, "xor_operands_equal");
    
    x = 8'hFF;
    y = 8'hFF;
    #1;
    check_xor_result(8'h00, "xor_operands_equal");
    
    x = 8'h00;
    y = 8'h00;
    #1;
    check_xor_result(8'h00, "xor_operands_equal");
    
    // Scenario: xor_operands_different
    x = 8'hA5;
    y = 8'h5A;
    #1;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'hF0;
    y = 8'h0F;
    #1;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'hAA;
    y = 8'h55;
    #1;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'h12;
    y = 8'h34;
    #1;
    check_xor_result(8'h26, "xor_operands_different");
    
    // Scenario: xor_operand_zero
    x = 8'h00;
    y = 8'hA5;
    #1;
    check_xor_result(8'hA5, "xor_operand_zero");
    
    x = 8'hA5;
    y = 8'h00;
    #1;
    check_xor_result(8'hA5, "xor_operand_zero");
    
    x = 8'h00;
    y = 8'hFF;
    #1;
    check_xor_result(8'hFF, "xor_operand_zero");
    
    x = 8'hFF;
    y = 8'h00;
    #1;
    check_xor_result(8'hFF, "xor_operand_zero");
    
    // Additional random-like checks
    x = 8'h3C;
    y = 8'hC3;
    #1;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'h55;
    y = 8'hAA;
    #1;
    check_xor_result(8'hFF, "xor_operands_different");
    
    x = 8'h0F;
    y = 8'hF0;
    #1;
    check_xor_result(8'hFF, "xor_operands_different");
    
    $display("PASS: [REQ_BITWISE_XOR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_CARRY_IN_INIT =====
module tb_REQ_CARRY_IN_INIT;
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
  
  // Task to check carry_in initialization
  task check_carry_init(input logic cin, input string scenario);
    // Test with zero operands
    x = {ADDER_WIDTH{1'b0}};
    y = {ADDER_WIDTH{1'b0}};
    carry_in = cin;
    ORsel = 0;
    XORsel = 0;
    #10; // Allow combinational logic to settle
    
    // Check that carry_out[0] equals carry_in
    if (carry_out[0] !== cin) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b with zero operands", 
             scenario, carry_out[0], cin); end
    end
    
    // Test with non-zero operands
    x = {{ADDER_WIDTH-1{1'b0}}, 1'b1};
    y = {ADDER_WIDTH{1'b0}};
    #10;
    
    // carry_out[0] should still be cin regardless of operands
    if (carry_out[0] !== cin) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b after x=1", 
             scenario, carry_out[0], cin); end
    end
    
    // Test with different ORsel and XORsel values
    ORsel = 1;
    XORsel = 1;
    #10;
    
    // carry_out[0] should still be cin regardless of control signals
    if (carry_out[0] !== cin) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b with ORsel=1, XORsel=1", 
             scenario, carry_out[0], cin); end
    end
    
    // Test with all ones operands
    x = {ADDER_WIDTH{1'b1}};
    y = {ADDER_WIDTH{1'b1}};
    #10;
    
    // carry_out[0] should still be cin regardless of operand values
    if (carry_out[0] !== cin) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b with all-ones operands", 
             scenario, carry_out[0], cin); end
    end
    
    $display("  %s: carry_in=%b initialized correctly", scenario, cin);
  endtask
  
  initial begin
    $display("Starting REQ_CARRY_IN_INIT tests");
    
    // Test carry_in = 0
    check_carry_init(1'b0, "carry_in_zero");
    
    // Test carry_in = 1
    check_carry_init(1'b1, "carry_in_one");
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();
    tb_REQ_CARRY_IN_INIT u_REQ_CARRY_IN_INIT();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done && u_REQ_CARRY_IN_INIT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

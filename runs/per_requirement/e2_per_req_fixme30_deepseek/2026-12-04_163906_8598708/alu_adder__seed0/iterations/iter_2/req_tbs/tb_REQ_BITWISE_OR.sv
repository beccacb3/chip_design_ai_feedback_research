`timescale 1ns/1ps

module tb_REQ_BITWISE_OR;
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
        $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: or_result = %0h, expected %0h (x=%0h, y=%0h)", 
               scenario, or_result, expected, x, y);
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
      $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: or_result = %0h, expected %0h", 
             or_result, 8'hFF);
    end
    
    // Verify that or_result updates when only x changes
    x = 8'h3C; y = 8'hC3;
    #1;
    if (or_result !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] x-only update: or_result = %0h, expected %0h", 
             or_result, 8'hFF);
    end
    
    // Verify that or_result updates when only y changes
    x = 8'h3C; y = 8'h00;
    #1;
    if (or_result !== 8'h3C) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] y-only update: or_result = %0h, expected %0h", 
             or_result, 8'h3C);
    end
    
    // Test with random values
    for (int i = 0; i < 20; i++) begin
      x = $urandom & 8'hFF;
      y = $urandom & 8'hFF;
      check_or_result(x | y, "random_values");
    end
    
    // All checks passed
    $display("PASS: [REQ_BITWISE_OR]");
    $finish;
  end

endmodule

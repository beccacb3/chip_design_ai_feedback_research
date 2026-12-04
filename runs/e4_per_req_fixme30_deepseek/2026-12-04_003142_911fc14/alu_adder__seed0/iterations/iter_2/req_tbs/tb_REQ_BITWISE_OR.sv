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
  
  // Task to check OR result
  task check_or_result;
    input [ADDER_WIDTH-1:0] expected;
    input string scenario;
    begin
      #1; // Allow combinational logic to settle
      if (or_result !== expected) begin
        $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: Expected or_result = %0h, got %0h (x=%0h, y=%0h)", 
               scenario, expected, or_result, x, y);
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
      $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = 00, got %0h", or_result);
    end
    
    x = 8'hFF;
    #1;
    if (or_result !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = FF, got %0h", or_result);
    end
    
    // Verify combinational update when y changes
    x = 8'h00;
    y = 8'h00;
    #1;
    if (or_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = 00, got %0h", or_result);
    end
    
    y = 8'hFF;
    #1;
    if (or_result !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] combinational update: Expected or_result = FF, got %0h", or_result);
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
    $finish;
  end

endmodule

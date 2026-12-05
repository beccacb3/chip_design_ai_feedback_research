`timescale 1ns/1ps

module tb_REQ_BITWISE_XOR;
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
        $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %0h, expected %0h", scenario, xor_result, expected);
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
          $fatal(1, "FAIL: [REQ_BITWISE_XOR] exhaustive check: x=%0h, y=%0h, xor_result=%0h, expected %0h", x, y, xor_result, (x ^ y));
        end
      end
    end
    
    $display("PASS: [REQ_BITWISE_XOR]");
    $finish;
  end

endmodule

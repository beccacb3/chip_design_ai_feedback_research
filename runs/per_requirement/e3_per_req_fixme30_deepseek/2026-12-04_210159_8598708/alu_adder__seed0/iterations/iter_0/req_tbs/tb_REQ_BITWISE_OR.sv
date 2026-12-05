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
  
  // Task to check OR result
  task check_or_result;
    input [ADDER_WIDTH-1:0] expected;
    input string test_name;
    begin
      #1; // Small delay for combinational logic to settle
      if (or_result !== expected) begin
        $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: Expected or_result = %0h, got %0h", 
               test_name, expected, or_result);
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
    
    // Test 1: or_operands_nonzero
    // Both operands have non-zero values
    x = 8'hA5;  // 1010_0101
    y = 8'h5A;  // 0101_1010
    #1;
    check_or_result(8'hFF, "or_operands_nonzero (A5|5A)");
    
    x = 8'hF0;  // 1111_0000
    y = 8'h0F;  // 0000_1111
    #1;
    check_or_result(8'hFF, "or_operands_nonzero (F0|0F)");
    
    x = 8'h12;  // 0001_0010
    y = 8'h34;  // 0011_0100
    #1;
    check_or_result(8'h36, "or_operands_nonzero (12|34)");
    
    // Test 2: or_operand_zero
    // One operand is zero
    x = 8'h00;
    y = 8'hFF;
    #1;
    check_or_result(8'hFF, "or_operand_zero (00|FF)");
    
    x = 8'hA5;
    y = 8'h00;
    #1;
    check_or_result(8'hA5, "or_operand_zero (A5|00)");
    
    x = 8'h00;
    y = 8'h00;
    #1;
    check_or_result(8'h00, "or_operand_zero (00|00)");
    
    // Test 3: or_all_ones
    // Both operands are all ones
    x = 8'hFF;
    y = 8'hFF;
    #1;
    check_or_result(8'hFF, "or_all_ones (FF|FF)");
    
    // Additional edge cases
    // Random pattern test
    x = 8'h55;  // 0101_0101
    y = 8'hAA;  // 1010_1010
    #1;
    check_or_result(8'hFF, "or_operands_nonzero (55|AA)");
    
    x = 8'h80;  // 1000_0000
    y = 8'h01;  // 0000_0001
    #1;
    check_or_result(8'h81, "or_operands_nonzero (80|01)");
    
    // Verify OR result is combinational - changes with x or y
    x = 8'h0F;
    y = 8'hF0;
    #1;
    check_or_result(8'hFF, "combinational check initial");
    
    // Change only x
    x = 8'hF0;
    #1;
    check_or_result(8'hF0, "combinational check x change");
    
    // Change only y
    y = 8'h0F;
    #1;
    check_or_result(8'hFF, "combinational check y change");
    
    // Verify OR result is independent of control signals
    x = 8'hA5;
    y = 8'h5A;
    ORsel = 1;
    XORsel = 1;
    #1;
    check_or_result(8'hFF, "OR independent of control signals");
    
    ORsel = 0;
    XORsel = 0;
    #1;
    check_or_result(8'hFF, "OR independent of control signals (reset)");
    
    // Verify OR result is independent of carry_in
    x = 8'hA5;
    y = 8'h5A;
    carry_in = 1;
    #1;
    check_or_result(8'hFF, "OR independent of carry_in");
    
    carry_in = 0;
    #1;
    check_or_result(8'hFF, "OR independent of carry_in (reset)");
    
    $display("PASS: [REQ_BITWISE_OR]");
    $finish;
  end

endmodule

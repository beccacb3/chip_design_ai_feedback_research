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
  
  // Task to check xor_result
  task check_xor_result(input [ADDER_WIDTH-1:0] expected, input string scenario);
    begin
      if (xor_result !== expected) begin
        $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %0h, expected %0h", scenario, xor_result, expected);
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
    $finish;
  end
  
endmodule

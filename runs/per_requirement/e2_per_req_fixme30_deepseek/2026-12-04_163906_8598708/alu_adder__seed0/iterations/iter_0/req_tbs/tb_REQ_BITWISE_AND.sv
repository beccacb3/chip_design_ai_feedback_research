module tb_REQ_BITWISE_AND;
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
        $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: Expected and_result = %0h, got %0h (x=%0h, y=%0h)", 
               scenario, expected, and_result, x, y);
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
      $fatal(1, "FAIL: [REQ_BITWISE_AND] combinational update: Expected and_result = 00, got %0h", and_result);
    end
    
    x = 8'h00; y = 8'hFF;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] combinational update: Expected and_result = 00, got %0h", and_result);
    end
    
    x = 8'hFF; y = 8'hFF;
    #1;
    if (and_result !== 8'hFF) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] combinational update: Expected and_result = FF, got %0h", and_result);
    end
    
    // Verify that and_result is independent of control signals
    // Change control signals and verify and_result doesn't change
    x = 8'hA5; y = 8'h5A;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] control independence: Expected and_result = 00, got %0h", and_result);
    end
    
    carry_in = 1;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] carry_in independence: Expected and_result = 00, got %0h", and_result);
    end
    
    ORsel = 1;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] ORsel independence: Expected and_result = 00, got %0h", and_result);
    end
    
    XORsel = 1;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] XORsel independence: Expected and_result = 00, got %0h", and_result);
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
          $fatal(1, "FAIL: [REQ_BITWISE_AND] exhaustive check: x=%0h, y=%0h, expected=%0h, got=%0h", 
                 x, y, (x & y), and_result);
        end
      end
    end
    
    $display("PASS: [REQ_BITWISE_AND]");
    $finish;
  end
  
endmodule

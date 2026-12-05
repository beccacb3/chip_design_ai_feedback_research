`timescale 1ns/1ps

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
  task check_and_result;
    input [ADDER_WIDTH-1:0] expected;
    input [ADDER_WIDTH-1:0] x_val;
    input [ADDER_WIDTH-1:0] y_val;
    begin
      #1; // Allow combinational logic to settle
      if (and_result !== expected) begin
        $fatal(1, "FAIL: [REQ_BITWISE_AND] and_result mismatch: x=%0h, y=%0h, expected=%0h, got=%0h", 
               x_val, y_val, expected, and_result);
      end
    end
  endtask
  
  // Test scenario: and_operands_nonzero
  task test_and_operands_nonzero;
    begin
      $display("  Testing and_operands_nonzero...");
      // Test with various non-zero operand combinations
      x = 8'hA5; y = 8'h5A;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'h0F;
      check_and_result(8'h0F, x, y);
      
      x = 8'hF0; y = 8'h0F;
      check_and_result(8'h00, x, y);
      
      x = 8'hAA; y = 8'h55;
      check_and_result(8'h00, x, y);
      
      x = 8'hC3; y = 8'h3C;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'hFF;
      check_and_result(8'hFF, x, y);
      
      x = 8'h80; y = 8'h80;
      check_and_result(8'h80, x, y);
      
      x = 8'h01; y = 8'h01;
      check_and_result(8'h01, x, y);
    end
  endtask
  
  // Test scenario: and_operand_zero
  task test_and_operand_zero;
    begin
      $display("  Testing and_operand_zero...");
      // Test with one operand being zero
      x = 8'h00; y = 8'hFF;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'h00;
      check_and_result(8'h00, x, y);
      
      x = 8'h00; y = 8'h00;
      check_and_result(8'h00, x, y);
      
      x = 8'h00; y = 8'hA5;
      check_and_result(8'h00, x, y);
      
      x = 8'h5A; y = 8'h00;
      check_and_result(8'h00, x, y);
    end
  endtask
  
  // Test scenario: and_all_ones
  task test_and_all_ones;
    begin
      $display("  Testing and_all_ones...");
      // Test with all ones in one or both operands
      x = 8'hFF; y = 8'hFF;
      check_and_result(8'hFF, x, y);
      
      x = 8'hFF; y = 8'h01;
      check_and_result(8'h01, x, y);
      
      x = 8'h80; y = 8'hFF;
      check_and_result(8'h80, x, y);
      
      x = 8'hFF; y = 8'h00;
      check_and_result(8'h00, x, y);
      
      x = 8'hFF; y = 8'hFF;
      check_and_result(8'hFF, x, y);
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all inputs
    x = 8'h00;
    y = 8'h00;
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;
    
    $display("Starting REQ_BITWISE_AND tests...");
    
    // Run all test scenarios
    test_and_operands_nonzero();
    test_and_operand_zero();
    test_and_all_ones();
    
    // Additional edge cases
    $display("  Testing additional edge cases...");
    
    // Test with random patterns
    for (int i = 0; i < 20; i++) begin
      x = $urandom;
      y = $urandom;
      check_and_result(x & y, x, y);
    end
    
    // Test with specific boundary values
    x = 8'h01; y = 8'hFE;
    check_and_result(8'h00, x, y);
    
    x = 8'h7F; y = 8'h80;
    check_and_result(8'h00, x, y);
    
    x = 8'h55; y = 8'hAA;
    check_and_result(8'h00, x, y);
    
    x = 8'h33; y = 8'hCC;
    check_and_result(8'h00, x, y);
    
    x = 8'h0F; y = 8'hF0;
    check_and_result(8'h00, x, y);
    
    // Verify and_result is combinational (updates with x or y changes)
    x = 8'hA5; y = 8'h5A;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] Combinational update check failed for x=0xA5, y=0x5A");
    end
    
    // Change only x
    x = 8'hFF;
    #1;
    if (and_result !== (8'hFF & 8'h5A)) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] Combinational update check failed after x change");
    end
    
    // Change only y
    y = 8'h0F;
    #1;
    if (and_result !== (8'hFF & 8'h0F)) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] Combinational update check failed after y change");
    end
    
    // Verify and_result is independent of control signals
    x = 8'hA5; y = 8'h5A;
    carry_in = 1'b1;
    ORsel = 1'b1;
    XORsel = 1'b1;
    #1;
    if (and_result !== 8'h00) begin
      $fatal(1, "FAIL: [REQ_BITWISE_AND] and_result should be independent of control signals");
    end
    
    // Reset control signals
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;
    
    $display("PASS: [REQ_BITWISE_AND]");
    $finish;
  end
  
endmodule

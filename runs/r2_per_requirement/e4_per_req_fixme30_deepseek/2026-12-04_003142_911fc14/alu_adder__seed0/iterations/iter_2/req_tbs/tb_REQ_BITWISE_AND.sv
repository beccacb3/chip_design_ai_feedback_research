module tb_REQ_BITWISE_AND;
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
        $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result = %0h, expected %0h", scenario, and_result, expected);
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
    $finish;
  end

endmodule

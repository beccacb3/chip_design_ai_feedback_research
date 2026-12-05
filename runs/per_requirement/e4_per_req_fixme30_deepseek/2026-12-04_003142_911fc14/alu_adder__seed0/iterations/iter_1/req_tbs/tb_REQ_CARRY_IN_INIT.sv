`timescale 1ns/1ps

module tb_REQ_CARRY_IN_INIT;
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
    // Set up test conditions with various operand values
    // Test 1: Zero operands
    x = 8'h00;
    y = 8'h00;
    carry_in = cin;
    ORsel = 0;
    XORsel = 0;
    #1;
    
    // Check that carry_out[0] equals carry_in
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (zero operands)", 
             scenario, carry_out[0], cin);
    end
    
    // Test 2: Non-zero operands
    x = 8'h01;
    y = 8'h01;
    #1;
    
    // carry_out[0] should still be cin
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (non-zero operands)", 
             scenario, carry_out[0], cin);
    end
    
    // Test 3: Maximum values
    x = 8'hFF;
    y = 8'hFF;
    #1;
    
    // carry_out[0] should still be cin
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (max operands)", 
             scenario, carry_out[0], cin);
    end
    
    // Test 4: Random operands
    for (int i = 0; i < 5; i++) begin
      x = $random;
      y = $random;
      #1;
      
      // carry_out[0] should still be cin
      if (carry_out[0] !== cin) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (random operands iter %0d)", 
               scenario, carry_out[0], cin, i);
      end
    end
    
    $display("  %s check passed", scenario);
  endtask
  
  initial begin
    $display("Starting REQ_CARRY_IN_INIT tests");
    
    // Test carry_in = 0
    check_carry_init(1'b0, "carry_in_zero");
    
    // Test carry_in = 1
    check_carry_init(1'b1, "carry_in_one");
    
    // Additional verification with different ORsel/XORsel combinations
    // to ensure carry_out[0] initialization is independent of control signals
    foreach (ORsel_val) begin
      foreach (XORsel_val) begin
        x = 8'hA5;
        y = 8'h5A;
        carry_in = 1'b0;
        ORsel = ORsel_val;
        XORsel = XORsel_val;
        #1;
        
        if (carry_out[0] !== 1'b0) begin
          $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_zero: carry_out[0] = %b, expected 0 (ORsel=%0d XORsel=%0d)", 
                 carry_out[0], ORsel_val, XORsel_val);
        end
        
        carry_in = 1'b1;
        #1;
        
        if (carry_out[0] !== 1'b1) begin
          $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[0] = %b, expected 1 (ORsel=%0d XORsel=%0d)", 
                 carry_out[0], ORsel_val, XORsel_val);
        end
      end
    end
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

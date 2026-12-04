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
  
  // Expected values
  logic [ADDER_WIDTH:0] exp_carry_out;
  logic [ADDER_WIDTH-1:0] exp_z;
  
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
    // Set up test conditions
    x = 8'h00;
    y = 8'h00;
    carry_in = cin;
    ORsel = 0;
    XORsel = 0;
    
    // Wait for combinational logic to settle
    #1;
    
    // Check that carry_out[0] equals carry_in
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b", 
             scenario, carry_out[0], cin);
    end
    
    // Verify with non-zero operands to ensure carry chain starts correctly
    x = 8'h01;
    y = 8'h01;
    #1;
    
    // Expected: 1 + 1 + cin = 2 + cin
    // carry_out[0] should still be cin
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b after operands change", 
             scenario, carry_out[0], cin);
    end
    
    // Check full addition result
    exp_carry_out = {1'b0, x} + {1'b0, y} + cin;
    exp_z = exp_carry_out[ADDER_WIDTH-1:0];
    
    if (z !== exp_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z = %h, expected %h", 
             scenario, z, exp_z);
    end
    
    if (carry_out !== exp_carry_out) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out = %h, expected %h", 
             scenario, carry_out, exp_carry_out);
    end
    
    // Test with maximum values to check carry propagation
    x = 8'hFF;
    y = 8'hFF;
    #1;
    
    exp_carry_out = {1'b0, x} + {1'b0, y} + cin;
    exp_z = exp_carry_out[ADDER_WIDTH-1:0];
    
    if (z !== exp_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z = %h, expected %h for max values", 
             scenario, z, exp_z);
    end
    
    if (carry_out !== exp_carry_out) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out = %h, expected %h for max values", 
             scenario, carry_out, exp_carry_out);
    end
    
    // Verify carry_out[0] still equals carry_in
    if (carry_out[0] !== cin) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b for max values", 
             scenario, carry_out[0], cin);
    end
    
    $display("  %s check passed", scenario);
  endtask
  
  initial begin
    $display("Starting REQ_CARRY_IN_INIT tests");
    
    // Test carry_in = 0
    check_carry_init(1'b0, "carry_in_zero");
    
    // Test carry_in = 1
    check_carry_init(1'b1, "carry_in_one");
    
    // Additional edge case: test with random operands
    for (int i = 0; i < 10; i++) begin
      x = $random;
      y = $random;
      carry_in = 1'b0;
      ORsel = 0;
      XORsel = 0;
      #1;
      
      exp_carry_out = {1'b0, x} + {1'b0, y} + carry_in;
      exp_z = exp_carry_out[ADDER_WIDTH-1:0];
      
      if (carry_out[0] !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_zero: carry_out[0] = %b, expected 0", carry_out[0]);
      end
      
      if (z !== exp_z) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_zero: z = %h, expected %h", z, exp_z);
      end
      
      if (carry_out !== exp_carry_out) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_zero: carry_out = %h, expected %h", carry_out, exp_carry_out);
      end
      
      // Test with carry_in = 1
      carry_in = 1'b1;
      #1;
      
      exp_carry_out = {1'b0, x} + {1'b0, y} + carry_in;
      exp_z = exp_carry_out[ADDER_WIDTH-1:0];
      
      if (carry_out[0] !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out[0] = %b, expected 1", carry_out[0]);
      end
      
      if (z !== exp_z) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: z = %h, expected %h", z, exp_z);
      end
      
      if (carry_out !== exp_carry_out) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_in_one: carry_out = %h, expected %h", carry_out, exp_carry_out);
      end
    end
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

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
  
  // Test task to check carry_in initialization
  task check_carry_in_init(input logic cin, input logic [ADDER_WIDTH-1:0] test_x, test_y);
    begin
      // Set inputs
      x = test_x;
      y = test_y;
      carry_in = cin;
      ORsel = 0;
      XORsel = 0;
      
      // Wait for combinational logic to settle
      #1;
      
      // Check that carry_out[0] equals carry_in
      if (carry_out[0] !== cin) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] = %b, expected %b (carry_in = %b)", 
               carry_out[0], cin, cin);
      end
      
      // Check that z[0] reflects the carry_in in the sum
      // With XORsel=0, z[0] = XxorY[0] ^ carry_out[0]
      if (z[0] !== (test_x[0] ^ test_y[0] ^ cin)) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] z[0] = %b, expected %b (carry_in = %b)", 
               z[0], (test_x[0] ^ test_y[0] ^ cin), cin);
      end
    end
  endtask
  
  initial begin
    // Test scenario: carry_in_zero
    $display("Testing carry_in = 0");
    check_carry_in_init(0, 8'h00, 8'h00);
    check_carry_in_init(0, 8'h01, 8'h02);
    check_carry_in_init(0, 8'hFF, 8'h01);
    check_carry_in_init(0, 8'hA5, 8'h5A);
    
    // Test scenario: carry_in_one
    $display("Testing carry_in = 1");
    check_carry_in_init(1, 8'h00, 8'h00);
    check_carry_in_init(1, 8'h01, 8'h02);
    check_carry_in_init(1, 8'hFF, 8'h01);
    check_carry_in_init(1, 8'hA5, 8'h5A);
    
    // Additional edge cases
    check_carry_in_init(0, 8'hFF, 8'hFF);
    check_carry_in_init(1, 8'hFF, 8'hFF);
    check_carry_in_init(0, 8'h80, 8'h80);
    check_carry_in_init(1, 8'h80, 8'h80);
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

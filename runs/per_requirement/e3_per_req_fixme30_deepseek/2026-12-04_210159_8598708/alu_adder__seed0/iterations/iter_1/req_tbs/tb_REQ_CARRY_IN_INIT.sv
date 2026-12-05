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
  task check_carry_in_init(input logic cin);
    begin
      // Set inputs with known values
      x = 8'h00;
      y = 8'h00;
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
      
      // Also verify with different x/y values to ensure carry_in initialization is independent
      x = 8'hA5;
      y = 8'h5A;
      #1;
      
      if (carry_out[0] !== cin) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] = %b, expected %b (carry_in = %b, x=0xA5, y=0x5A)", 
               carry_out[0], cin, cin);
      end
      
      x = 8'hFF;
      y = 8'h01;
      #1;
      
      if (carry_out[0] !== cin) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] = %b, expected %b (carry_in = %b, x=0xFF, y=0x01)", 
               carry_out[0], cin, cin);
      end
    end
  endtask
  
  initial begin
    // Test scenario: carry_in_zero
    $display("Testing carry_in = 0");
    check_carry_in_init(0);
    
    // Test scenario: carry_in_one
    $display("Testing carry_in = 1");
    check_carry_in_init(1);
    
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

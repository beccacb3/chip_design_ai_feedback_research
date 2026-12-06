module tb_REQ_ADDITION_WITH_XORSEL;

  parameter ADDER_WIDTH = 8;
  reg [ADDER_WIDTH - 1 :0] x;
  reg [ADDER_WIDTH - 1 :0] y;
  reg carry_in;
  reg ORsel;
  reg XORsel;
  wire [ADDER_WIDTH - 1 :0] xor_result;
  wire [ADDER_WIDTH - 1 :0] or_result;
  wire [ADDER_WIDTH - 1 :0] and_result;
  wire [ADDER_WIDTH :0] carry_out;
  wire [ADDER_WIDTH - 1 :0] z;

  // Instantiate the DUT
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

  // Task to check the output against expected values
  task check_output;
    input [ADDER_WIDTH - 1 :0] expected_z;
    input [ADDER_WIDTH - 1 :0] expected_xor_result;
    input [ADDER_WIDTH - 1 :0] expected_or_result;
    input [ADDER_WIDTH - 1 :0] expected_and_result;
    input [ADDER_WIDTH :0] expected_carry_out;
    begin
      if (z !== expected_z) 
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Unexpected z value: got %b, expected %b", z, expected_z);
      if (xor_result !== expected_xor_result) 
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Unexpected xor_result: got %b, expected %b", xor_result, expected_xor_result);
      if (or_result !== expected_or_result) 
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Unexpected or_result: got %b, expected %b", or_result, expected_or_result);
      if (and_result !== expected_and_result) 
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Unexpected and_result: got %b, expected %b", and_result, expected_and_result);
      if (carry_out !== expected_carry_out) 
        $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Unexpected carry_out: got %b, expected %b", carry_out, expected_carry_out);
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: XORsel enabled, no carry
    x = 8'b00001111; 
    y = 8'b00000001; 
    carry_in = 0; 
    ORsel = 0; 
    XORsel = 1; 
    #10;
    check_output(8'b00001110, 8'b00001110, 8'b00001111, 8'b00000000, 9'b000000000);

    // Test case 2: XORsel disabled, no carry
    x = 8'b00001111; 
    y = 8'b00000001; 
    carry_in = 0; 
    ORsel = 0; 
    XORsel = 0; 
    #10;
    check_output(8'b00001110, 8'b00001110, 8'b00001111, 8'b00000000, 9'b000000000);

    // Test case 3: XORsel enabled, with carry
    x = 8'b00001111; 
    y = 8'b00000001; 
    carry_in = 1; 
    ORsel = 0; 
    XORsel = 1; 
    #10;
    check_output(8'b00001110, 8'b00001110, 8'b00001111, 8'b00000000, 9'b000000001);

    // Test case 4: XORsel disabled, with carry
    x = 8'b00001111; 
    y = 8'b00000001; 
    carry_in = 1; 
    ORsel = 0; 
    XORsel = 0; 
    #10;
    check_output(8'b00001110, 8'b00001110, 8'b00001111, 8'b00000000, 9'b000000001);

    // If all tests pass
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule

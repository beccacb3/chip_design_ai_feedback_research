module tb_alu_adder;

  parameter ADDER_WIDTH = 8;

  // DUT signals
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

  // Task to check results
  task check_results;
    input [ADDER_WIDTH - 1 :0] expected_z;
    input [ADDER_WIDTH - 1 :0] expected_xor;
    input [ADDER_WIDTH - 1 :0] expected_or;
    input [ADDER_WIDTH - 1 :0] expected_and;
    input [ADDER_WIDTH :0] expected_carry_out;
    
    if (z !== expected_z) 
      $fatal(1, "FAIL: z mismatch. Expected: %b, Got: %b", expected_z, z);
    if (xor_result !== expected_xor) 
      $fatal(1, "FAIL: xor_result mismatch. Expected: %b, Got: %b", expected_xor, xor_result);
    if (or_result !== expected_or) 
      $fatal(1, "FAIL: or_result mismatch. Expected: %b, Got: %b", expected_or, or_result);
    if (and_result !== expected_and) 
      $fatal(1, "FAIL: and_result mismatch. Expected: %b, Got: %b", expected_and, and_result);
    if (carry_out !== expected_carry_out) 
      $fatal(1, "FAIL: carry_out mismatch. Expected: %b, Got: %b", expected_carry_out, carry_out);
  endtask

  // Test procedure
  initial begin
    // Test case 1: Basic addition without carry
    x = 8'b00001111; 
    y = 8'b00000001; 
    carry_in = 1'b0; 
    ORsel = 1'b0; 
    XORsel = 1'b0; 
    #10;
    check_results(8'b00010000, 8'b00001110, 8'b00001111, 8'b00000000, 9'b00010000);

    // Test case 2: Addition with carry
    x = 8'b11111111; 
    y = 8'b00000001; 
    carry_in = 1'b0; 
    ORsel = 1'b0; 
    XORsel = 1'b0; 
    #10;
    check_results(8'b00000000, 8'b11111110, 8'b11111111, 8'b00000001, 9'b00000000);

    // Test case 3: XOR operation
    x = 8'b10101010; 
    y = 8'b01010101; 
    carry_in = 1'b0; 
    ORsel = 1'b0; 
    XORsel = 1'b1; 
    #10;
    check_results(8'b11111111, 8'b11111111, 8'b11111111, 8'b00000000, 9'b00000000);

    // Test case 4: OR operation
    x = 8'b10101010; 
    y = 8'b01010101; 
    carry_in = 1'b0; 
    ORsel = 1'b1; 
    XORsel = 1'b0; 
    #10;
    check_results(8'b11111111, 8'b11111111, 8'b11111111, 8'b00000000, 9'b00000000);

    // Test case 5: AND operation
    x = 8'b10101010; 
    y = 8'b01010101; 
    carry_in = 1'b0; 
    ORsel = 1'b0; 
    XORsel = 1'b0; 
    #10;
    check_results(8'b00000000, 8'b00000000, 8'b00000000, 8'b00000000, 9'b00000000);

    // Test case 6: Addition with carry_in
    x = 8'b00001111; 
    y = 8'b00000001; 
    carry_in = 1'b1; 
    ORsel = 1'b0; 
    XORsel = 1'b0; 
    #10;
    check_results(8'b00010001, 8'b00001110, 8'b00001111, 8'b00000000, 9'b00010001);

    // Test case 7: Edge case with maximum values
    x = 8'b11111111; 
    y = 8'b11111111; 
    carry_in = 1'b1; 
    ORsel = 1'b0; 
    XORsel = 1'b0; 
    #10;
    check_results(8'b11111110, 8'b11111111, 8'b11111111, 8'b11111111, 9'b11111111);

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

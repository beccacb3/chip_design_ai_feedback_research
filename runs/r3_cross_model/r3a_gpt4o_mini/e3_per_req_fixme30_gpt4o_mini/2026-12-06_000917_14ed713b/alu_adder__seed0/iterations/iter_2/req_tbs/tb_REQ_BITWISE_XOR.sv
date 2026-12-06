module tb_REQ_BITWISE_XOR;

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

  // Task to check the XOR result
  task check_xor_result(input [ADDER_WIDTH - 1 :0] expected);
    if (xor_result !== expected) begin
      $fatal(1, "FAIL: [REQ_BITWISE_XOR] Expected xor_result = %b, got %b", expected, xor_result);
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: xor_operands_equal
    x = 8'b10101010;
    y = 8'b10101010;
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #1; // Wait for the output to settle
    check_xor_result(8'b00000000); // Expected result

    // Test case 2: xor_operands_different
    x = 8'b11001100;
    y = 8'b00110011;
    #1; // Wait for the output to settle
    check_xor_result(8'b11111111); // Expected result

    // Test case 3: xor_operand_zero
    x = 8'b00000000;
    y = 8'b11111111;
    #1; // Wait for the output to settle
    check_xor_result(8'b11111111); // Expected result

    // Test case 4: xor_both_zero
    x = 8'b00000000;
    y = 8'b00000000;
    #1; // Wait for the output to settle
    check_xor_result(8'b00000000); // Expected result

    // Test case 5: xor_with_one
    x = 8'b11111111;
    y = 8'b00000001;
    #1; // Wait for the output to settle
    check_xor_result(8'b11111110); // Expected result

    // If all checks pass
    $display("PASS: [REQ_BITWISE_XOR]");
    $finish;
  end

endmodule

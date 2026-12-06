module tb_REQ_BITWISE_OR;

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

  // Task to check OR result
  task check_or_result(input [ADDER_WIDTH - 1 :0] expected);
    if (or_result !== expected) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] Expected or_result = %b, got %b", expected, or_result);
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: or_operands_nonzero
    x = 8'b10101010; // 0xAA
    y = 8'b01010101; // 0x55
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #1; // Wait for combinational logic to settle
    check_or_result(8'b11111111); // Expected: 0xFF

    // Test case 2: or_operand_zero
    x = 8'b10101010; // 0xAA
    y = 8'b00000000; // 0x00
    #1; // Wait for combinational logic to settle
    check_or_result(8'b10101010); // Expected: 0xAA

    // Test case 3: or_all_ones
    x = 8'b11111111; // 0xFF
    y = 8'b11111111; // 0xFF
    #1; // Wait for combinational logic to settle
    check_or_result(8'b11111111); // Expected: 0xFF

    // If all checks pass
    $display("PASS: [REQ_BITWISE_OR]");
    $finish;
  end

endmodule

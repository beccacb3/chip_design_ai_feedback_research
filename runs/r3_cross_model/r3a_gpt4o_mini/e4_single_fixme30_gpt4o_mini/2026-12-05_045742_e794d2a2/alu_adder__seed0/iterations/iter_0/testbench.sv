module tb_alu_adder;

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

  initial begin
    // Test Bitwise AND
    test_bitwise_and();
    // Test Bitwise OR
    test_bitwise_or();
    // Test Bitwise XOR
    test_bitwise_xor();
    // Test Carry In Initialization
    test_carry_in_init();
    // Test Addition with XORsel
    test_addition_with_xorsel();
    // Test Carry Propagation with ORsel
    test_carry_propagation_with_orsel();

    $display("ALL TESTS PASSED");
    $finish;
  end

  task test_bitwise_and();
    // Test cases for AND operation
    x = 8'b10101010; y = 8'b11001100; #1;
    if (and_result !== 8'b10001000) $fatal(1, "[REQ_BITWISE_AND] FAIL: and_operands_nonzero");

    x = 8'b00000000; y = 8'b11001100; #1;
    if (and_result !== 8'b00000000) $fatal(1, "[REQ_BITWISE_AND] FAIL: and_operand_zero");

    x = 8'b11111111; y = 8'b11111111; #1;
    if (and_result !== 8'b11111111) $fatal(1, "[REQ_BITWISE_AND] FAIL: and_all_ones");
  endtask

  task test_bitwise_or();
    // Test cases for OR operation
    x = 8'b10101010; y = 8'b11001100; #1;
    if (or_result !== 8'b11101110) $fatal(1, "[REQ_BITWISE_OR] FAIL: or_operands_nonzero");

    x = 8'b00000000; y = 8'b11001100; #1;
    if (or_result !== 8'b11001100) $fatal(1, "[REQ_BITWISE_OR] FAIL: or_operand_zero");

    x = 8'b11111111; y = 8'b11111111; #1;
    if (or_result !== 8'b11111111) $fatal(1, "[REQ_BITWISE_OR] FAIL: or_all_ones");
  endtask

  task test_bitwise_xor();
    // Test cases for XOR operation
    x = 8'b10101010; y = 8'b11001100; #1;
    if (xor_result !== 8'b01100110) $fatal(1, "[REQ_BITWISE_XOR] FAIL: xor_operands_different");

    x = 8'b11110000; y = 8'b11110000; #1;
    if (xor_result !== 8'b00000000) $fatal(1, "[REQ_BITWISE_XOR] FAIL: xor_operands_equal");

    x = 8'b00000000; y = 8'b11111111; #1;
    if (xor_result !== 8'b11111111) $fatal(1, "[REQ_BITWISE_XOR] FAIL: xor_operand_zero");
  endtask

  task test_carry_in_init();
    // Test cases for carry_in initialization
    carry_in = 0; x = 8'b00000001; y = 8'b00000001; #1;
    if (carry_out[0] !== 1'b0) $fatal(1, "[REQ_CARRY_IN_INIT] FAIL: carry_in_zero");

    carry_in = 1; x = 8'b00000001; y = 8'b00000001; #1;
    if (carry_out[0] !== 1'b1) $fatal(1, "[REQ_CARRY_IN_INIT] FAIL: carry_in_one");
  endtask

  task test_addition_with_xorsel();
    // Test cases for addition with XORsel
    XORsel = 0; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #1;
    if (z !== 8'b00000010) $fatal(1, "[REQ_ADDITION_WITH_XORSEL] FAIL: xorsel_disabled");

    XORsel = 1; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #1;
    if (z !== 8'b00000010) $fatal(1, "[REQ_ADDITION_WITH_XORSEL] FAIL: xorsel_enabled");

    XORsel = 1; carry_in = 1; x = 8'b00000001; y = 8'b00000001; #1;
    if (z !== 8'b00000011) $fatal(1, "[REQ_ADDITION_WITH_XORSEL] FAIL: xorsel_enabled_with_carry");

    XORsel = 0; carry_in = 1; x = 8'b00000001; y = 8'b00000001; #1;
    if (z !== 8'b00000010) $fatal(1, "[REQ_ADDITION_WITH_XORSEL] FAIL: xorsel_disabled_with_carry");
  endtask

  task test_carry_propagation_with_orsel();
    // Test cases for carry propagation with ORsel
    ORsel = 0; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #1;
    if (carry_out[1] !== 1'b0) $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: normal_carry_generate");

    ORsel = 0; carry_in = 1; x = 8'b00000001; y = 8'b00000001; #1;
    if (carry_out[1] !== 1'b1) $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: normal_carry_propagate");

    ORsel = 0; carry_in = 0; x = 8'b00000000; y = 8'b00000000; #1;
    if (carry_out[1] !== 1'b0) $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: normal_carry_kill");

    ORsel = 1; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #1;
    if (carry_out[1] !== 1'b1) $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: or_mode_nonzero");

    ORsel = 1; carry_in = 0; x = 8'b00000000; y = 8'b00000000; #1;
    if (carry_out[1] !== 1'b0) $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: or_mode_zero");

    ORsel = 1; carry_in = 1; x = 8'b00000000; y = 8'b00000000; #1;
    if (carry_out[1] !== 1'b1) $fatal(1, "[REQ_CARRY_PROPAGATION_WITH_ORSEL] FAIL: or_mode_without_incoming_carry");
  endtask

endmodule

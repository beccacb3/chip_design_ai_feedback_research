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
    // [REQ_BITWISE_AND]
    x = 8'b10101010; y = 8'b11001100; #10;
    if (and_result !== (x & y)) $fatal(1, "FAIL: Bitwise AND failed [REQ_BITWISE_AND]");
    
    x = 8'b10101010; y = 8'b00000000; #10;
    if (and_result !== (x & y)) $fatal(1, "FAIL: AND with zero failed [REQ_BITWISE_AND]");
    
    x = 8'b11111111; y = 8'b11111111; #10;
    if (and_result !== (x & y)) $fatal(1, "FAIL: AND with all ones failed [REQ_BITWISE_AND]");

    // Test Bitwise OR
    // [REQ_BITWISE_OR]
    x = 8'b10101010; y = 8'b11001100; #10;
    if (or_result !== (x | y)) $fatal(1, "FAIL: Bitwise OR failed [REQ_BITWISE_OR]");
    
    x = 8'b10101010; y = 8'b00000000; #10;
    if (or_result !== (x | y)) $fatal(1, "FAIL: OR with zero failed [REQ_BITWISE_OR]");
    
    x = 8'b11111111; y = 8'b11111111; #10;
    if (or_result !== (x | y)) $fatal(1, "FAIL: OR with all ones failed [REQ_BITWISE_OR]");

    // Test Bitwise XOR
    // [REQ_BITWISE_XOR]
    x = 8'b10101010; y = 8'b11001100; #10;
    if (xor_result !== (x ^ y)) $fatal(1, "FAIL: Bitwise XOR failed [REQ_BITWISE_XOR]");
    
    x = 8'b10101010; y = 8'b10101010; #10;
    if (xor_result !== (x ^ y)) $fatal(1, "FAIL: XOR with equal operands failed [REQ_BITWISE_XOR]");
    
    x = 8'b00000000; y = 8'b10101010; #10;
    if (xor_result !== (x ^ y)) $fatal(1, "FAIL: XOR with zero operand failed [REQ_BITWISE_XOR]");

    // Test Carry In Initialization
    // [REQ_CARRY_IN_INIT]
    carry_in = 0; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (carry_out[0] !== carry_in) $fatal(1, "FAIL: Carry In initialization failed [REQ_CARRY_IN_INIT]");
    
    carry_in = 1; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (carry_out[0] !== carry_in) $fatal(1, "FAIL: Carry In initialization failed [REQ_CARRY_IN_INIT]");

    // Test Addition with XORsel
    // [REQ_ADDITION_WITH_XORSEL]
    XORsel = 0; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (z !== (x ^ y)) $fatal(1, "FAIL: Addition with XORsel disabled failed [REQ_ADDITION_WITH_XORSEL]");
    
    XORsel = 1; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (z !== (x ^ y) + carry_in) $fatal(1, "FAIL: Addition with XORsel enabled failed [REQ_ADDITION_WITH_XORSEL]");
    
    XORsel = 1; carry_in = 1; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (z !== (x ^ y) + carry_in) $fatal(1, "FAIL: Addition with XORsel enabled and carry failed [REQ_ADDITION_WITH_XORSEL]");

    // Test Carry Propagation with ORsel
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL]
    ORsel = 0; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (carry_out[1] !== (x[0] & y[0])) $fatal(1, "FAIL: Normal carry generation failed [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    
    ORsel = 1; carry_in = 0; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (carry_out[1] !== (x[0] | y[0])) $fatal(1, "FAIL: OR mode carry generation failed [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    
    ORsel = 0; carry_in = 1; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (carry_out[1] !== (x[0] & y[0])) $fatal(1, "FAIL: Normal carry with incoming carry failed [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    
    ORsel = 1; carry_in = 1; x = 8'b00000001; y = 8'b00000001; #10;
    #10; // Allow time for DUT to process
    if (carry_out[1] !== (x[0] | y[0])) $fatal(1, "FAIL: OR mode carry with incoming carry failed [REQ_CARRY_PROPAGATION_WITH_ORSEL]");

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

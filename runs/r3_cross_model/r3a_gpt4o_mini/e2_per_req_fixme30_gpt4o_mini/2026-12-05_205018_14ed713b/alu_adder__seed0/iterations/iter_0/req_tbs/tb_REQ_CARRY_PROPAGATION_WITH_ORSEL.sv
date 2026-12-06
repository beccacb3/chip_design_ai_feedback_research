module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;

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

  // Task to check carry propagation
  task check_carry_propagation(input [ADDER_WIDTH - 1 :0] expected_carry_out, input [ADDER_WIDTH - 1 :0] expected_z);
    if (carry_out !== expected_carry_out) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] carry_out mismatch: expected %b, got %b", expected_carry_out, carry_out);
    end
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] z mismatch: expected %b, got %b", expected_z, z);
    end
  endtask

  initial begin
    // Test normal carry generate
    x = 8'b11111111; // 255
    y = 8'b00000001; // 1
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    check_carry_propagation(9'b000000001, 8'b00000000); // Expected carry_out = 1, z = 0

    // Test normal carry propagate
    x = 8'b00001111; // 15
    y = 8'b00001111; // 15
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    check_carry_propagation(9'b000000001, 8'b00011110); // Expected carry_out = 1, z = 30

    // Test normal carry kill
    x = 8'b00001111; // 15
    y = 8'b11110000; // 240
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;
    check_carry_propagation(9'b000000000, 8'b11111111); // Expected carry_out = 0, z = 255

    // Test OR mode with non-zero
    x = 8'b00001111; // 15
    y = 8'b00000001; // 1
    carry_in = 0;
    ORsel = 1;
    XORsel = 0;
    #10;
    check_carry_propagation(9'b000000001, 8'b00001111); // Expected carry_out = 1, z = 15

    // Test OR mode with zero
    x = 8'b00000000; // 0
    y = 8'b00000000; // 0
    carry_in = 0;
    ORsel = 1;
    XORsel = 0;
    #10;
    check_carry_propagation(9'b000000000, 8'b00000000); // Expected carry_out = 0, z = 0

    // Test OR mode without incoming carry
    x = 8'b00001111; // 15
    y = 8'b00000000; // 0
    carry_in = 0;
    ORsel = 1;
    XORsel = 0;
    #10;
    check_carry_propagation(9'b000000000, 8'b00001111); // Expected carry_out = 0, z = 15

    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end

endmodule

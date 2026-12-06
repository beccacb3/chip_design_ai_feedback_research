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
    // Test cases for carry propagation with ORsel
    test_normal_carry_generate();
    test_normal_carry_propagate();
    test_normal_carry_kill();
    test_or_mode_nonzero();
    test_or_mode_zero();
    test_or_mode_without_incoming_carry();

    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end

  task test_normal_carry_generate();
    // Test case where carry is generated
    x = 8'b11000000; // 192
    y = 8'b01000000; // 64
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #10;

    if (carry_out !== 1) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate failed");

    if (z !== 8'b10000000) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate z mismatch");
  endtask

  task test_normal_carry_propagate();
    // Test case where carry is propagated
    x = 8'b11111111; // 255
    y = 8'b00000001; // 1
    carry_in = 1;
    ORsel = 0;
    XORsel = 0;
    #10;

    if (carry_out !== 1) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate failed");

    if (z !== 8'b00000000) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate z mismatch");
  endtask

  task test_normal_carry_kill();
    // Test case where carry is killed
    x = 8'b10101010; // 170
    y = 8'b01010101; // 85
    carry_in = 1;
    ORsel = 0;
    XORsel = 0;
    #10;

    if (carry_out !== 1) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill failed");

    if (z !== 8'b11111111) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill z mismatch");
  endtask

  task test_or_mode_nonzero();
    // Test case where ORsel is 1 and carry is non-zero
    x = 8'b11001100; // 204
    y = 8'b00110011; // 51
    carry_in = 1;
    ORsel = 1;
    XORsel = 0;
    #10;

    if (carry_out !== 1) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero failed");

    if (z !== 8'b11111111) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero z mismatch");
  endtask

  task test_or_mode_zero();
    // Test case where ORsel is 1 and carry is zero
    x = 8'b11001100; // 204
    y = 8'b00110011; // 51
    carry_in = 0;
    ORsel = 1;
    XORsel = 0;
    #10;

    if (carry_out !== 1) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero failed");

    if (z !== 8'b11111111) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero z mismatch");
  endtask

  task test_or_mode_without_incoming_carry();
    // Test case where ORsel is 1 and no incoming carry
    x = 8'b00001111; // 15
    y = 8'b11110000; // 240
    carry_in = 0;
    ORsel = 1;
    XORsel = 0;
    #10;

    if (carry_out !== 1) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry failed");

    if (z !== 8'b11111111) 
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry z mismatch");
  endtask

endmodule

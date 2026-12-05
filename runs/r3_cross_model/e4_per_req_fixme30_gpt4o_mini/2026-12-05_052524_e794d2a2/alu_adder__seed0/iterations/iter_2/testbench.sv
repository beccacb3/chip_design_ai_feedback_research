`timescale 1ns/1ps

// ===== Requirement Group: REQ_BITWISE_AND =====
module tb_REQ_BITWISE_AND;
    reg __req_done = 1'b0;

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

  // Task to check the AND result
  task check_and_result(input [ADDER_WIDTH - 1 :0] expected);
    if (and_result !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] Expected and_result = %b, got %b", expected, and_result); end
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: Non-zero operands
    x = 8'b10101010; 
    y = 8'b11001100; 
    carry_in = 0; 
    ORsel = 0; 
    XORsel = 0;
    #1; // Wait for combinational logic to settle
    check_and_result(8'b10001000); // Expected AND result

    // Test case 2: One operand zero
    x = 8'b10101010; 
    y = 8'b00000000; 
    #1; // Wait for combinational logic to settle
    check_and_result(8'b00000000); // Expected AND result

    // Test case 3: Both operands zero
    x = 8'b00000000; 
    y = 8'b00000000; 
    #1; // Wait for combinational logic to settle
    check_and_result(8'b00000000); // Expected AND result

    // Test case 4: All ones
    x = 8'b11111111; 
    y = 8'b11111111; 
    #1; // Wait for combinational logic to settle
    check_and_result(8'b11111111); // Expected AND result

    // Test case 5: Mixed values
    x = 8'b10101010; 
    y = 8'b01010101; 
    #1; // Wait for combinational logic to settle
    check_and_result(8'b00000000); // Expected AND result

    // If all checks pass
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] Expected or_result = %b, got %b", expected, or_result); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_XOR =====
module tb_REQ_BITWISE_XOR;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] Expected xor_result = %b, got %b", expected, xor_result); end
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
    #1; // Wait for the DUT to settle
    check_xor_result(8'b00000000); // Expected result

    // Test case 2: xor_operands_different
    x = 8'b11001100;
    y = 8'b00110011;
    #1; // Wait for the DUT to settle
    check_xor_result(8'b11111111); // Expected result

    // Test case 3: xor_operand_zero
    x = 8'b00000000;
    y = 8'b11111111;
    #1; // Wait for the DUT to settle
    check_xor_result(8'b11111111); // Expected result

    // Test case 4: xor_both_zero
    x = 8'b00000000;
    y = 8'b00000000;
    #1; // Wait for the DUT to settle
    check_xor_result(8'b00000000); // Expected result

    // Test case 5: xor_with_one
    x = 8'b11111111;
    y = 8'b00000001;
    #1; // Wait for the DUT to settle
    check_xor_result(8'b11111110); // Expected result

    // If all checks pass
    $display("PASS: [REQ_BITWISE_XOR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

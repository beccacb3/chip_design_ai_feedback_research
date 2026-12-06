module tb_REQ_BITWISE_AND;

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
      $fatal(1, "FAIL: [REQ_BITWISE_AND] Expected and_result = %b, got %b", expected, and_result);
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
    $finish;
  end

endmodule

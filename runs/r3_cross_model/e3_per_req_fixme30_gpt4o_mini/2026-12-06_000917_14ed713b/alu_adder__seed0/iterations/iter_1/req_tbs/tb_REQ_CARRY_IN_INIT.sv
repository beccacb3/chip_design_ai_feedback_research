module tb_REQ_CARRY_IN_INIT;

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
  alu_adder dut (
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

  // Task to check carry_out initialization
  task check_carry_out_init(input bit expected_carry_out);
    if (carry_out[0] !== expected_carry_out) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] expected %0b, got %0b", expected_carry_out, carry_out[0]);
    end
  endtask

  // Test procedure
  initial begin
    // Test case 1: carry_in = 0
    x = 8'b00000001; // Arbitrary value
    y = 8'b00000001; // Arbitrary value
    carry_in = 0;
    ORsel = 0;
    XORsel = 0;
    #2; // Wait for the DUT to process inputs
    check_carry_out_init(1'b0); // Check carry_out[0] should be 0

    // Test case 2: carry_in = 1
    carry_in = 1;
    #2; // Wait for the DUT to process inputs
    check_carry_out_init(1'b1); // Check carry_out[0] should be 1

    // If all checks pass
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

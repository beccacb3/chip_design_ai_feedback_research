module tb_REQ_CARRY_IN_INIT;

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

  // Task to initialize inputs
  task init_inputs();
    begin
      x = 8'b00000000;
      y = 8'b00000000;
      carry_in = 1'b0;
      ORsel = 1'b0;
      XORsel = 1'b0;
    end
  endtask

  // Task to check carry_out initialization
  task check_carry_out(input bit expected_carry_out);
    begin
      if (carry_out[0] !== expected_carry_out) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] expected %b, got %b", expected_carry_out, carry_out[0]);
      end
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: carry_in = 0
    init_inputs();
    carry_in = 1'b0;
    #10; // Wait for DUT to process
    check_carry_out(1'b0); // Check carry_out[0]

    // Test case 2: carry_in = 1
    init_inputs();
    carry_in = 1'b1;
    #10; // Wait for DUT to process
    check_carry_out(1'b1); // Check carry_out[0]

    // If all checks pass
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

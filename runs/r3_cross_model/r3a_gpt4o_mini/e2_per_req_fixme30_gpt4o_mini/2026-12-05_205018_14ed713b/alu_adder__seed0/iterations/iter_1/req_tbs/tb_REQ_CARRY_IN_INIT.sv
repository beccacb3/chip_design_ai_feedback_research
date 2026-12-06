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

  // Task to initialize inputs
  task init_inputs;
    begin
      x = 0;
      y = 0;
      carry_in = 0;
      ORsel = 0;
      XORsel = 0;
    end
  endtask

  // Task to check carry_out initialization
  task check_carry_out(input bit expected_carry_out);
    begin
      if (carry_out[0] !== expected_carry_out) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] carry_out[0] expected %0b, got %0b", expected_carry_out, carry_out[0]);
      end
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: carry_in = 0
    init_inputs();
    carry_in = 0;
    #10; // Wait for DUT to settle
    check_carry_out(0); // Check if carry_out[0] is initialized to carry_in

    // Test case 2: carry_in = 1
    init_inputs();
    carry_in = 1;
    #10; // Wait for DUT to settle
    check_carry_out(1); // Check if carry_out[0] is initialized to carry_in

    // If all checks pass
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule

module tb_REQ_SPECIAL_CASE_INFINITY;

  // Parameters
  localparam INFINITY = 64'h7FF0000000000000; // IEEE 754 representation of positive infinity
  localparam NEG_INFINITY = 64'hFFF0000000000000; // IEEE 754 representation of negative infinity
  localparam NaN = 64'h7FFFFFFFFFFFFFFF; // IEEE 754 representation of NaN

  // DUT signals
  reg clk;
  reg rst;
  reg enable;
  reg fpu_op; // 0 for add, 1 for sub
  reg [1:0] rmode; // rounding mode
  reg [63:0] opa, opb;
  wire [63:0] out;
  wire ready;

  // Instantiate the DUT
  fpu_addsub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .fpu_op(fpu_op),
    .rmode(rmode),
    .opa(opa),
    .opb(opb),
    .out(out),
    .ready(ready)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    #10;
    rst = 0;
    #10; // Allow time for DUT to stabilize after reset

    // Test cases for infinity handling
    test_infinity_cases();
    
    // If all tests pass
    $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
    $finish;
  end

  // Task to test infinity cases
  task test_infinity_cases();
    // Case 1: opa is infinity
    perform_test(INFINITY, 64'h0000000000000001, 0, 2'b00, INFINITY);

    // Case 2: opb is infinity
    perform_test(64'h0000000000000001, INFINITY, 0, 2'b00, INFINITY);

    // Case 3: both operands are infinity
    perform_test(INFINITY, INFINITY, 0, 2'b00, INFINITY);

    // Case 4: opa is negative infinity
    perform_test(NEG_INFINITY, 64'h0000000000000001, 0, 2'b00, NEG_INFINITY);

    // Case 5: opb is negative infinity
    perform_test(64'h0000000000000001, NEG_INFINITY, 0, 2'b00, NEG_INFINITY);

    // Case 6: both operands are negative infinity
    perform_test(NEG_INFINITY, NEG_INFINITY, 0, 2'b00, NEG_INFINITY);

    // Case 7: opa is NaN
    perform_test(NaN, 64'h0000000000000001, 0, 2'b00, NaN);

    // Case 8: opb is NaN
    perform_test(64'h0000000000000001, NaN, 0, 2'b00, NaN);
  endtask

  // Task to perform a test case
  task perform_test(input [63:0] a, input [63:0] b, input logic op, input [1:0] mode, input [63:0] expected);
    begin
      opa = a; 
      opb = b; 
      fpu_op = op; 
      rmode = mode; 
      enable = 1;
      #10; // Allow time for DUT to process
      enable = 0; // Disable after one clock cycle
      wait(ready); // Wait for the DUT to be ready
      check_output(expected);
    end
  endtask

  // Task to check output
  task check_output(input [63:0] expected);
    if (out !== expected) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Expected output: %h, Got: %h", expected, out);
    end
  endtask

endmodule

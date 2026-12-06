module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;

  // Parameters
  localparam CLK_PERIOD = 10;

  // DUT Signals
  reg clk;
  reg rst;
  reg enable;
  reg [63:0] opa;
  reg [63:0] opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  // Instantiate the DUT
  fpu_sub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .opa(opa),
    .opb(opb),
    .fpu_op(fpu_op),
    .sign(sign),
    .diff_2(diff_2),
    .exponent_2(exponent_2)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    rst = 0;
    #(CLK_PERIOD);

    // Test cases for normalization and exponent adjustment
    test_normal_shift();
    test_shift_exceeds_exponent();
    test_shift_equals_55();
    test_shift_less_than_55();
    test_shift_equals_exponent();

    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end

  // Task for normal shift
  task test_normal_shift();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Expected: diff_2 = 1.0 (0x3FF0000000000000), exponent_2 = 1023 (0x3FF)
    check_outputs(64'h3FF0000000000000, 11'b01111111111);
  endtask

  // Task for shift exceeds exponent
  task test_shift_exceeds_exponent();
    enable = 1;
    opa = 64'h0000000000000001; // Denormalized number
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Expected: diff_2 = 0 (0x0000000000000000), exponent_2 = 0 (0x000)
    check_outputs(64'h0000000000000000, 11'b00000000000);
  endtask

  // Task for shift equals 55
  task test_shift_equals_55();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3F80000000000000; // 1.0
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Expected: diff_2 = 1.0 (0x3FF0000000000000), exponent_2 = 1023 (0x3FF)
    check_outputs(64'h3FF0000000000000, 11'b01111111111);
  endtask

  // Task for shift less than 55
  task test_shift_less_than_55();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3F00000000000000; // 0.5
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Expected: diff_2 = 1.5 (0x3FF8000000000000), exponent_2 = 1023 (0x3FF)
    check_outputs(64'h3FF8000000000000, 11'b01111111111);
  endtask

  // Task for shift equals exponent
  task test_shift_equals_exponent();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Expected: diff_2 = 0 (0x0000000000000000), exponent_2 = 0 (0x000)
    check_outputs(64'h0000000000000000, 11'b00000000000);
  endtask

  // Function to check outputs
  task check_outputs(input [63:0] expected_diff, input [10:0] expected_exponent);
    if (diff_2 !== expected_diff[55:0]) begin
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Expected diff_2 = %h, got %h", expected_diff[55:0], diff_2);
    end
    if (exponent_2 !== expected_exponent) begin
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Expected exponent_2 = %b, got %b", expected_exponent, exponent_2);
    end
  endtask

endmodule

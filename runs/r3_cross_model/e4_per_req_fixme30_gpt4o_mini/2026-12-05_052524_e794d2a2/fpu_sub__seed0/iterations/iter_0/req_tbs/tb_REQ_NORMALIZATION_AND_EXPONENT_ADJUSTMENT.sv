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
    fpu_op = 3'b000; // Subtraction
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (exponent_2 !== 11'b00000000001) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] normal_shift: Expected exponent_2 = 1, got %b", exponent_2);
    if (diff_2 !== 56'h0000000000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] normal_shift: Expected diff_2 = 0, got %h", diff_2);
    
    enable = 0;
    #(CLK_PERIOD);
  end

  // Task for shift exceeds exponent
  task test_shift_exceeds_exponent();
    enable = 1;
    opa = 64'h0000000000000001; // Denormalized number
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (exponent_2 !== 11'b00000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent: Expected exponent_2 = 0, got %b", exponent_2);
    if (diff_2 !== 56'h0000000000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent: Expected diff_2 = 0, got %h", diff_2);
    
    enable = 0;
    #(CLK_PERIOD);
  end

  // Task for shift equals 55
  task test_shift_equals_55();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000; // Subtraction
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (exponent_2 !== 11'b00000000001) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_equals_55: Expected exponent_2 = 1, got %b", exponent_2);
    if (diff_2 !== 56'h0000000000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_equals_55: Expected diff_2 = 0, got %h", diff_2);
    
    enable = 0;
    #(CLK_PERIOD);
  end

  // Task for shift less than 55
  task test_shift_less_than_55();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FE0000000000000; // 1.5
    fpu_op = 3'b000; // Subtraction
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (exponent_2 !== 11'b00000000001) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_less_than_55: Expected exponent_2 = 1, got %b", exponent_2);
    if (diff_2 !== 56'h0000000000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_less_than_55: Expected diff_2 = 0, got %h", diff_2);
    
    enable = 0;
    #(CLK_PERIOD);
  end

  // Task for shift equals exponent
  task test_shift_equals_exponent();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (exponent_2 !== 11'b00000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_equals_exponent: Expected exponent_2 = 0, got %b", exponent_2);
    if (diff_2 !== 56'h0000000000000000) 
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_equals_exponent: Expected diff_2 = 0, got %h", diff_2);
    
    enable = 0;
    #(CLK_PERIOD);
  end

endmodule

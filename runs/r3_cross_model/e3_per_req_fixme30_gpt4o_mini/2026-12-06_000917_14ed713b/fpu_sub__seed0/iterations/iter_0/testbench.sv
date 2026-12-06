`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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
    // Test reset behavior
    reset_asserted();
    reset_asserted_with_enable();
    
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check reset behavior
  task reset_asserted;
    begin
      // Assert reset
      rst = 1;
      enable = 0;
      opa = 64'h0;
      opb = 64'h0;
      fpu_op = 3'b000;

      // Wait for a clock cycle
      @(posedge clk);
      
      // Check outputs after reset
      if (sign !== 1'b0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign should be 0 after reset"); end
      if (diff_2 !== 56'h0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 should be 0 after reset"); end
      if (exponent_2 !== 11'h0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 should be 0 after reset"); end

      // Deassert reset
      rst = 0;
      @(posedge clk);
    end
  endtask

  // Task to check reset behavior with enable
  task reset_asserted_with_enable;
    begin
      // Assert reset
      rst = 1;
      enable = 1; // Enable should not affect reset behavior
      opa = 64'h0;
      opb = 64'h0;
      fpu_op = 3'b000;

      // Wait for a clock cycle
      @(posedge clk);
      
      // Check outputs after reset
      if (sign !== 1'b0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign should be 0 after reset with enable"); end
      if (diff_2 !== 56'h0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 should be 0 after reset with enable"); end
      if (exponent_2 !== 11'h0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 should be 0 after reset with enable"); end

      // Deassert reset
      rst = 0;
      @(posedge clk);
    end
  endtask

endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;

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
    
    rst = 0; // Release reset
    #(CLK_PERIOD);

    // Test cases
    enabled_operation();
    enabled_with_nonzero_operands();
    enabled_with_denormal_operand();
    enabled_with_zero_operand();
    pipeline_disabled();

    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task for enabled operation
  task enabled_operation();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000; // Subtraction operation
    #(CLK_PERIOD);

    // Check decomposition
    if (dut.exponent_a !== 11'b10000000000) // Exponent of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch"); end
    if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch"); end
    if (dut.exponent_b !== 11'b01111111111) // Exponent of 1.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch"); end
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 1.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch"); end
  endtask

  // Task for enabled with non-zero operands
  task enabled_with_nonzero_operands();
    enable = 1;
    opa = 64'h4040000000000000; // 3.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction operation
    #(CLK_PERIOD);

    // Check decomposition
    if (dut.exponent_a !== 11'b10000000001) // Exponent of 3.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch"); end
    if (dut.mantissa_a !== 52'b1000000000000000000000000000000000000000000000000000) // Mantissa of 3.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch"); end
    if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch"); end
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch"); end
  endtask

  // Task for enabled with denormal operand
  task enabled_with_denormal_operand();
    enable = 1;
    opa = 64'h0000000000000001; // Denormalized number
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction operation
    #(CLK_PERIOD);

    // Check decomposition
    if (dut.exponent_a !== 11'b00000000000) // Exponent of denormalized number
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch"); end
    if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000001) // Mantissa of denormalized number
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch"); end
    if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch"); end
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch"); end
  endtask

  // Task for enabled with zero operand
  task enabled_with_zero_operand();
    enable = 1;
    opa = 64'h0000000000000000; // Zero
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction operation
    #(CLK_PERIOD);

    // Check decomposition
    if (dut.exponent_a !== 11'b00000000000) // Exponent of zero
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch"); end
    if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of zero
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch"); end
    if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch"); end
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch"); end
  endtask

  // Task for pipeline disabled
  task pipeline_disabled();
    enable = 0; // Disable operation
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000; // Subtraction operation
    #(CLK_PERIOD);

    // Check that decomposition does not occur
    if (dut.exponent_a !== 11'b0) // Expect no change
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a should not change"); end
    if (dut.mantissa_a !== 52'b0) // Expect no change
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a should not change"); end
    if (dut.exponent_b !== 11'b0) // Expect no change
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b should not change"); end
    if (dut.mantissa_b !== 52'b0) // Expect no change
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b should not change"); end
  endtask

endmodule

// ===== Requirement Group: REQ_OPERAND_COMPARISON =====
module tb_REQ_OPERAND_COMPARISON;
    reg __req_done = 1'b0;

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
    opa = 64'b0;
    opb = 64'b0;
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    rst = 0;
    #(CLK_PERIOD);

    // Test cases
    test_exponent_a_greater();
    test_exponent_a_equal();
    test_exponent_a_less();
    test_equal_exponent_mantissa_a_greater();
    test_equal_exponent_mantissa_a_equal();
    test_equal_exponent_mantissa_a_less();

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test exponent_a > exponent_b
  task test_exponent_a_greater();
    opa = 64'h4120000000000000; // 10.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (!dut.exponent_a > dut.exponent_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent_a should be greater than exponent_b"); end
    if (!dut.mantissa_a >= dut.mantissa_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] mantissa_a should be greater than or equal to mantissa_b"); end
    if (!dut.a_gtet_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] operand a should be greater than or equal to operand b"); end
  endtask

  // Task to test exponent_a == exponent_b
  task test_exponent_a_equal();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (dut.exponent_a != dut.exponent_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent_a should be equal to exponent_b"); end
    if (!dut.mantissa_a >= dut.mantissa_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] mantissa_a should be greater than or equal to mantissa_b"); end
    if (!dut.a_gtet_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] operand a should be greater than or equal to operand b"); end
  endtask

  // Task to test exponent_a < exponent_b
  task test_exponent_a_less();
    opa = 64'h3f80000000000000; // 1.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (dut.exponent_a >= dut.exponent_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent_a should be less than exponent_b"); end
    if (dut.mantissa_a >= dut.mantissa_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] mantissa_a should not be greater than or equal to mantissa_b"); end
    if (dut.a_gtet_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] operand a should not be greater than or equal to operand b"); end
  endtask

  // Task to test equal exponent, mantissa_a > mantissa_b
  task test_equal_exponent_mantissa_a_greater();
    opa = 64'h4020000000000000; // 4.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (dut.exponent_a != dut.exponent_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponents should be equal"); end
    if (!dut.mantissa_a > dut.mantissa_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] mantissa_a should be greater than mantissa_b"); end
    if (!dut.a_gtet_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] operand a should be greater than or equal to operand b"); end
  endtask

  // Task to test equal exponent, mantissa_a == mantissa_b
  task test_equal_exponent_mantissa_a_equal();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (dut.exponent_a != dut.exponent_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponents should be equal"); end
    if (!dut.mantissa_a == dut.mantissa_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] mantissa_a should be equal to mantissa_b"); end
    if (!dut.a_gtet_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] operand a should be greater than or equal to operand b"); end
  endtask

  // Task to test equal exponent, mantissa_a < mantissa_b
  task test_equal_exponent_mantissa_a_less();
    opa = 64'h3f80000000000000; // 1.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (dut.exponent_a != dut.exponent_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponents should be equal"); end
    if (dut.mantissa_a >= dut.mantissa_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] mantissa_a should not be greater than or equal to mantissa_b"); end
    if (dut.a_gtet_b) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] operand a should not be greater than or equal to operand b"); end
  endtask

endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
    reg __req_done = 1'b0;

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

  // Task to reset the DUT
  task reset_dut;
    begin
      rst = 1;
      #(CLK_PERIOD);
      rst = 0;
      #(CLK_PERIOD);
    end
  endtask

  // Task to perform the test
  task perform_test(input [63:0] a, input [63:0] b, input [2:0] op, input expected_sign);
    begin
      opa = a;
      opb = b;
      fpu_op = op;
      enable = 1;
      #(CLK_PERIOD); // Wait for one clock cycle
      enable = 0;
      #(CLK_PERIOD); // Wait for output to settle

      // Check the sign output
      if (sign !== expected_sign) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Expected sign: %b, got: %b", expected_sign, sign); end
      end
    end
  endtask

  // Test scenarios
  initial begin
    // Reset DUT
    reset_dut;

    // Test case: a >= b
    perform_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1'b0); // 2.0 - 1.0 = 1.0 (sign = 0)
    perform_test(64'h4000000000000000, 64'h4000000000000000, 3'b000, 1'b0); // 2.0 - 2.0 = 0.0 (sign = 0)
    perform_test(64'h4000000000000000, 64'h3FE0000000000000, 3'b000, 1'b0); // 2.0 - 0.5 = 1.5 (sign = 0)
    perform_test(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 1'b1); // -2.0 - 1.0 = -3.0 (sign = 1)

    // Test case: a < b
    perform_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1); // 1.0 - 2.0 = -1.0 (sign = 1)
    perform_test(64'h3FE0000000000000, 64'h4000000000000000, 3'b000, 1'b1); // 0.5 - 2.0 = -1.5 (sign = 1)

    // Test case: a < b with other operation
    perform_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 1'b0); // 1.0 + 2.0 = 3.0 (sign = 0)

    // Test case: a >= b with negative opa
    perform_test(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 1'b1); // -2.0 - 1.0 = -3.0 (sign = 1)

    // Test case: b selected positive sign bit
    perform_test(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1'b0); // 1.0 - 0.5 = 0.5 (sign = 0)

    // Test case: b selected negative sign bit
    perform_test(64'h3FF0000000000000, 64'hC000000000000000, 3'b000, 1'b0); // 1.0 - (-2.0) = 3.0 (sign = 0)

    // All tests passed
    $display("PASS: [REQ_SIGN_DETERMINATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTION =====
module tb_REQ_OPERAND_SELECTION;
    reg __req_done = 1'b0;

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
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0; // Release reset
        #(CLK_PERIOD);

        // Test cases
        test_operand_selection(64'h4000000000000000, 64'h3FF0000000000000); // a > b
        test_operand_selection(64'h3FF0000000000000, 64'h4000000000000000); // a < b
        test_operand_selection(64'h4000000000000000, 64'h4000000000000000); // a == b

        $display("PASS: [REQ_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test operand selection
    task test_operand_selection(input logic [63:0] a, input logic [63:0] b);
        begin
            // Set inputs
            opa = a;
            opb = b;
            enable = 1;
            fpu_op = 3'b000; // Assuming a default operation code

            // Wait for one clock cycle
            #(CLK_PERIOD);
            enable = 0; // Disable after setting inputs

            // Check operand selection
            if (a > b) begin
                if (dut.exponent_large !== extract_exponent(a) || 
                    dut.mantissa_large !== extract_mantissa(a) ||
                    dut.exponent_small !== extract_exponent(b) || 
                    dut.mantissa_small !== extract_mantissa(b)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a > b selection failed"); end
                end
            end else if (a < b) begin
                if (dut.exponent_large !== extract_exponent(b) || 
                    dut.mantissa_large !== extract_mantissa(b) ||
                    dut.exponent_small !== extract_exponent(a) || 
                    dut.mantissa_small !== extract_mantissa(a)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a < b selection failed"); end
                end
            end else begin
                if (dut.exponent_large !== extract_exponent(a) || 
                    dut.mantissa_large !== extract_mantissa(a) ||
                    dut.exponent_small !== extract_exponent(b) || 
                    dut.mantissa_small !== extract_mantissa(b)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a == b selection failed"); end
                end
            end
        end
    endtask

    // Function to extract exponent from a 64-bit floating-point number
    function logic [10:0] extract_exponent(input logic [63:0] value);
        return value[62:52]; // IEEE 754 exponent bits
    endfunction

    // Function to extract mantissa from a 64-bit floating-point number
    function logic [51:0] extract_mantissa(input logic [63:0] value);
        return value[51:0]; // IEEE 754 mantissa bits
    endfunction

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;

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
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        test_small_operand_denormal();
        test_large_operand_denormal();
        test_large_norm_small_denorm_case();
        test_small_operand_nonzero_by_exponent();
        test_small_operand_nonzero_by_mantissa();
        test_small_operand_zero();

        $display("PASS: [REQ_DENORMAL_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test small operand denormal
    task test_small_operand_denormal();
        // Small operand denormalized (exponent = 0, non-zero mantissa)
        opa = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Denormalized
        opb = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(1, 0, 0);
    endtask

    // Task to test large operand denormal
    task test_large_operand_denormal();
        // Large operand denormalized (exponent = 0, non-zero mantissa)
        opa = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Denormalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 1, 0);
    endtask

    // Task to test large normalized and small denormalized case
    task test_large_norm_small_denorm_case();
        opa = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Denormalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 1, 1);
    endtask

    // Task to test small operand non-zero by exponent
    task test_small_operand_nonzero_by_exponent();
        opa = 64'b0_00000001_0000000000000000000000000000000000000000000000000000; // Non-zero by exponent
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000000; // Zero
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 0, 0);
    endtask

    // Task to test small operand non-zero by mantissa
    task test_small_operand_nonzero_by_mantissa();
        opa = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Non-zero by mantissa
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000000; // Zero
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 0, 0);
    endtask

    // Task to test small operand zero
    task test_small_operand_zero();
        opa = 64'b0_00000000_0000000000000000000000000000000000000000000000000000; // Zero
        opb = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 0, 0);
    endtask

    // Check denormal conditions
    task check_denormal_conditions(input int small_is_denorm, input int large_is_denorm, input int large_norm_small_denorm);
        if (small_is_denorm !== (exponent_2 == 0 && diff_2[54:0] != 0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal check failed"); end
        end
        if (large_is_denorm !== (exponent_2 == 0 && diff_2[54:0] != 0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal check failed"); end
        end
        if (large_norm_small_denorm !== (exponent_2 != 0 && diff_2[54:0] == 0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case check failed"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_EXPONENT_ALIGNMENT =====
module tb_REQ_EXPONENT_ALIGNMENT;
    reg __req_done = 1'b0;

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
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        test_normal_exponent_difference();
        test_large_norm_small_denorm_difference();
        test_equal_exponents();

        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for normal exponent difference
    task test_normal_exponent_difference();
        // Example: opa = 1.5 (0x3FF8000000000000), opb = 0.5 (0x3FE0000000000000)
        opa = 64'h3FF8000000000000; // 1.5
        opb = 64'h3FE0000000000000; // 0.5
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;

        // Check expected results
        if (sign !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 1.5 - 0.5"); end
        if (diff_2 !== 56'h00000000000000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0 for 1.5 - 0.5"); end
        if (exponent_2 !== 11'b01111111111) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 1023 for 1.5 - 0.5"); end
    endtask

    // Task for large normalized and small denormalized difference
    task test_large_norm_small_denorm_difference();
        // Example: opa = 1.0 (0x3FF0000000000000), opb = 0.1 (denormalized)
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000001; // Denormalized small value
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;

        // Check expected results
        if (sign !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 1.0 - denorm"); end
        if (diff_2 !== 56'h00000000000000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0 for 1.0 - denorm"); end
        if (exponent_2 !== 11'b01111111111) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 1023 for 1.0 - denorm"); end
    endtask

    // Task for equal exponents
    task test_equal_exponents();
        // Example: opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;

        // Check expected results
        if (sign !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 2.0 - 1.0"); end
        if (diff_2 !== 56'h00000000000000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0 for 2.0 - 1.0"); end
        if (exponent_2 !== 11'b01111111111) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 1023 for 2.0 - 1.0"); end
    endtask

endmodule

// ===== Requirement Group: REQ_MANTISSA_ALIGNMENT =====
module tb_REQ_MANTISSA_ALIGNMENT;
    reg __req_done = 1'b0;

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
        #(CLK_PERIOD) rst = 0;

        // Test cases
        test_both_normalized();
        test_large_denormal();
        test_small_denormal();
        test_shift_makes_subtrahend_zero();
        test_shift_does_not_zero_subtrahend();

        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test both normalized numbers
    task test_both_normalized();
        // Example normalized numbers
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 1.0
    endtask

    // Task to test large denormal number
    task test_large_denormal();
        opa = 64'h0000000000000001; // Small denormal number
        opb = 64'h4008000000000000; // 3.0
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 2.9999999999999998
    endtask

    // Task to test small denormal number
    task test_small_denormal();
        opa = 64'h0000000000000001; // Small denormal number
        opb = 64'h0000000000000002; // Another small denormal number
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b1, 56'h00000000000000, 11'b00000000000); // Expected: -1.0
    endtask

    // Task to test when shift makes subtrahend zero
    task test_shift_makes_subtrahend_zero();
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h0000000000000001; // Small denormal number
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 2.9999999999999998
    endtask

    // Task to test when shift does not zero subtrahend
    task test_shift_does_not_zero_subtrahend();
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 1.0
    endtask

    // Function to check results
    task check_results(input logic expected_sign, input logic [55:0] expected_diff, input logic [10:0] expected_exponent);
        if (sign !== expected_sign) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Sign mismatch"); end
        end
        if (diff_2 !== expected_diff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Diff mismatch"); end
        end
        if (exponent_2 !== expected_exponent) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Exponent mismatch"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_SUBTRACTION =====
module tb_REQ_SUBTRACTION;
    reg __req_done = 1'b0;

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
    
    rst = 0; // Release reset
    #(CLK_PERIOD);

    // Test cases
    perform_subtraction(64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
    perform_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    perform_subtraction(64'h4000000000000000, 64'h4000000000000000); // 2.0 - 2.0
    perform_subtraction(64'h3FE0000000000000, 64'h3FD0000000000000); // 0.5 - 0.25

    // End of tests
    $display("PASS: [REQ_SUBTRACTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform subtraction and check results
  task perform_subtraction(input [63:0] a, input [63:0] b);
    begin
      opa = a;
      opb = b;
      fpu_op = 3'b000; // Assuming this is the operation code for subtraction
      enable = 1;
      #(CLK_PERIOD); // Wait for one clock cycle

      // Check results
      check_results(a, b);
      enable = 0; // Disable after operation
      #(CLK_PERIOD); // Wait for one clock cycle
    end
  endtask

  // Task to check results
  task check_results(input [63:0] a, input [63:0] b);
    reg [63:0] expected_result;
    reg expected_sign;
    reg [10:0] expected_exponent;
    reg [55:0] expected_diff;

    begin
      // Calculate expected results
      expected_result = a - b; // Simple subtraction for expected result
      expected_sign = (expected_result[63] == 1) ? 1 : 0; // Sign bit
      expected_exponent = expected_result[62:52]; // Exponent bits
      expected_diff = expected_result[51:0]; // Mantissa bits

      // Check sign
      if (sign !== expected_sign) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Unexpected sign output"); end

      // Check diff_2
      if (diff_2 !== expected_diff) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Unexpected diff_2 output"); end

      // Check exponent_2
      if (exponent_2 !== expected_exponent) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Unexpected exponent_2 output"); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_SHIFT_DETECTION =====
module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
    reg __req_done = 1'b0;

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

  // DUT Instance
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

  // Clock Generation
  initial begin
    clk = 0;
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test Procedure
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

    // Test Cases
    test_diff_msb_set();
    test_diff_second_bit_set();
    test_diff_zero();
    test_diff_shift_2();
    test_large_normalization_shift();

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Test Case: diff_msb_set
  task test_diff_msb_set();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (diff_2[55] !== 1'b1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_msb_set failed"); end
  endtask

  // Test Case: diff_second_bit_set
  task test_diff_second_bit_set();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FE0000000000000; // 1.5
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (diff_2[54] !== 1'b1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_second_bit_set failed"); end
  endtask

  // Test Case: diff_zero
  task test_diff_zero();
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (diff_2 !== 56'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero failed"); end
  endtask

  // Test Case: diff_shift_2
  task test_diff_shift_2();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000001; // 2.0000000000000001
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (diff_2 !== 56'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_shift_2 failed"); end
  endtask

  // Test Case: large_normalization_shift
  task test_large_normalization_shift();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h0000000000000001; // Denormalized number
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD);
    enable = 0;
    #(CLK_PERIOD);
    
    if (diff_2 !== 56'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift failed"); end
  endtask

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Expected diff_2 = %h, got %h", expected_diff[55:0], diff_2); end
    end
    if (exponent_2 !== expected_exponent) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Expected exponent_2 = %b, got %b", expected_exponent, exponent_2); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_FINAL_RESULT_COMPOSITION =====
module tb_REQ_FINAL_RESULT_COMPOSITION;
    reg __req_done = 1'b0;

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

        // Test cases
        normal_output();
        normalized_input_denormal_output();
        shift_equals_55_output();
        shift_not_55_output();

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for normal output
    task normal_output();
        // Test case: Normal output
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b10000000000) // Expected exponent for 1.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Normal output exponent mismatch"); end
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for 1.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Normal output mantissa mismatch"); end
    endtask

    // Task for normalized input leading to denormal output
    task normalized_input_denormal_output();
        // Test case: Normalized input leading to denormal output
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b00000000000) // Expected exponent for denormalized output
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Denormal output exponent mismatch"); end
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for denormalized output
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Denormal output mantissa mismatch"); end
    endtask

    // Task for shift equals 55 output
    task shift_equals_55_output();
        // Test case: Shift equals 55
        opa = 64'h0000000000000001; // Denormalized number
        opb = 64'h0000000000000001; // Denormalized number
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b00000000000) // Expected exponent for shift equals 55
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift equals 55 output exponent mismatch"); end
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for shift equals 55
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift equals 55 output mantissa mismatch"); end
    endtask

    // Task for shift not equals 55 output
    task shift_not_55_output();
        // Test case: Shift not equals 55
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b10000000000) // Expected exponent for 1.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift not equals 55 output exponent mismatch"); end
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for 1.0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift not equals 55 output mantissa mismatch"); end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_OPERAND_COMPARISON u_REQ_OPERAND_COMPARISON();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_OPERAND_SELECTION u_REQ_OPERAND_SELECTION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();
    tb_REQ_EXPONENT_ALIGNMENT u_REQ_EXPONENT_ALIGNMENT();
    tb_REQ_MANTISSA_ALIGNMENT u_REQ_MANTISSA_ALIGNMENT();
    tb_REQ_SUBTRACTION u_REQ_SUBTRACTION();
    tb_REQ_NORMALIZATION_SHIFT_DETECTION u_REQ_NORMALIZATION_SHIFT_DETECTION();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_FINAL_RESULT_COMPOSITION u_REQ_FINAL_RESULT_COMPOSITION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_OPERAND_SELECTION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done && u_REQ_EXPONENT_ALIGNMENT.__req_done && u_REQ_MANTISSA_ALIGNMENT.__req_done && u_REQ_SUBTRACTION.__req_done && u_REQ_NORMALIZATION_SHIFT_DETECTION.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_FINAL_RESULT_COMPOSITION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

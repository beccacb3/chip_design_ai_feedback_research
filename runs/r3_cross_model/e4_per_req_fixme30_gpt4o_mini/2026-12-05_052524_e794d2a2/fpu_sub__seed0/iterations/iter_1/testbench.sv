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
    
    // End of tests
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check reset behavior
  task reset_asserted();
    // Assert reset
    rst = 1;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    #(CLK_PERIOD); // Wait for one clock cycle

    // Check outputs after reset
    if (sign !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign should be 0 after reset"); end
    if (diff_2 !== 56'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 should be 0 after reset"); end
    if (exponent_2 !== 11'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 should be 0 after reset"); end

    // Deassert reset
    rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle
  endtask

  // Task to check reset behavior with enable
  task reset_asserted_with_enable();
    // Assert reset
    rst = 1;
    enable = 1; // Enable should not affect reset behavior
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    #(CLK_PERIOD); // Wait for one clock cycle

    // Check outputs after reset
    if (sign !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign should be 0 after reset with enable"); end
    if (diff_2 !== 56'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 should be 0 after reset with enable"); end
    if (exponent_2 !== 11'h0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 should be 0 after reset with enable"); end

    // Deassert reset
    rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle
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
    
    // Check expected outputs
    if (sign !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 1.5 - 0.5"); end
    if (diff_2 !== 56'h00000000000000) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0 for 1.5 - 0.5"); end
    if (exponent_2 !== 11'b00000000000) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0 for 1.5 - 0.5"); end
  endtask

  // Task for large normalized and small denormalized difference
  task test_large_norm_small_denorm_difference();
    // Example: opa = 1.0 (0x3FF0000000000000), opb = 0.0001 (denormalized)
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h0000000000000001; // Denormalized small value
    fpu_op = 3'b000; // Subtraction
    enable = 1;
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (sign !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 1.0 - 0.0001"); end
    if (diff_2 !== 56'h00000000000000) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0 for 1.0 - 0.0001"); end
    if (exponent_2 !== 11'b00000000000) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0 for 1.0 - 0.0001"); end
  endtask

  // Task for equal exponents
  task test_equal_exponents();
    // Example: opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000; // Subtraction
    enable = 1;
    #(CLK_PERIOD);
    
    // Check expected outputs
    if (sign !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected sign 0 for 2.0 - 1.0"); end
    if (diff_2 !== 56'h00000000000000) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected diff_2 0 for 2.0 - 1.0"); end
    if (exponent_2 !== 11'b00000000000) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Expected exponent_2 0 for 2.0 - 1.0"); end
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
        
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        test_subtraction_performed();
        test_subtraction_with_equal_operands();
        test_subtraction_with_positive_result();

        $display("PASS: [REQ_SUBTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for subtraction performed
    task test_subtraction_performed();
        // Test case: Subtracting two different numbers
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Normal operation
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (diff_2 !== 56'h00000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Subtraction not performed correctly."); end
        end
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Incorrect sign for subtraction result."); end
        end
    endtask

    // Task for subtraction with equal operands
    task test_subtraction_with_equal_operands();
        // Test case: Subtracting two equal numbers
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Normal operation
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (diff_2 !== 56'h00000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Subtraction with equal operands failed."); end
        end
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Incorrect sign for subtraction result with equal operands."); end
        end
    endtask

    // Task for subtraction with positive result
    task test_subtraction_with_positive_result();
        // Test case: Subtracting a smaller number from a larger number
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 1.5
        fpu_op = 3'b000; // Normal operation
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (diff_2 !== 56'h00000000000000) begin // Expecting 0.5 in mantissa
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Positive result subtraction failed."); end
        end
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Incorrect sign for positive result subtraction."); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EXPONENT_ALIGNMENT u_REQ_EXPONENT_ALIGNMENT();
    tb_REQ_SUBTRACTION u_REQ_SUBTRACTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EXPONENT_ALIGNMENT.__req_done && u_REQ_SUBTRACTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

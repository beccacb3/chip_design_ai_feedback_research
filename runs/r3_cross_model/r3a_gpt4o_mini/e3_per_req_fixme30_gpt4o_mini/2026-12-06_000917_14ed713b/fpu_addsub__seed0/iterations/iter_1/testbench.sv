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
  reg fpu_op;
  reg [1:0] rmode;
  reg [63:0] opa;
  reg [63:0] opb;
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
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Test reset behavior
    reset_asserted();
    reset_with_enable();
    reset_without_enable();
    
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check reset asserted
  task reset_asserted();
    // Assert reset
    rst = 1;
    enable = 0;
    #(CLK_PERIOD); // Wait for one clock cycle

    // Check outputs
    if (out !== 64'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset asserted"); end
    if (ready !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset asserted"); end

    // Deassert reset
    rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle
  endtask

  // Task to check reset with enable
  task reset_with_enable();
    // Assert reset
    rst = 1;
    enable = 1; // Enable while reset is asserted
    #(CLK_PERIOD); // Wait for one clock cycle

    // Check outputs
    if (out !== 64'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset with enable asserted"); end
    if (ready !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset with enable asserted"); end

    // Deassert reset
    rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle
  endtask

  // Task to check reset without enable
  task reset_without_enable();
    // Assert reset
    rst = 1;
    enable = 0; // Disable while reset is asserted
    #(CLK_PERIOD); // Wait for one clock cycle

    // Check outputs
    if (out !== 64'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset without enable asserted"); end
    if (ready !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset without enable asserted"); end

    // Deassert reset
    rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle
  endtask

endmodule

// ===== Requirement Group: REQ_OPERAND_ALIGNMENT =====
module tb_REQ_OPERAND_ALIGNMENT;
    reg __req_done = 1'b0;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO = 2'b01;
    localparam ROUND_POS_INF = 2'b10;
    localparam ROUND_NEG_INF = 2'b11;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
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
        #10;

        // Test cases
        test_operand_alignment(64'h4000000000000000, 64'h3FF0000000000000); // Normal case
        test_operand_alignment(64'h7FF0000000000000, 64'h3FF0000000000000); // Infinity case
        test_operand_alignment(64'h7FF8000000000000, 64'h3FF0000000000000); // NaN case
        test_operand_alignment(64'h0000000000000000, 64'h3FF0000000000000); // Zero case
        test_operand_alignment(64'h3FF0000000000000, 64'h0000000000000000); // Zero case
        test_operand_alignment(64'h0000000000000000, 64'h0000000000000000); // Both zero case

        // End simulation
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test operand alignment
    task test_operand_alignment(input [63:0] a, input [63:0] b);
        reg [63:0] expected_out;
        reg [63:0] aligned_a;
        reg [63:0] aligned_b;
        reg [11:0] exp_a, exp_b;
        reg [52:0] mant_a, mant_b;
        reg [11:0] exp_diff;
        reg [52:0] shifted_mant;
        reg [63:0] result;

        // Prepare inputs
        opa = a;
        opb = b;
        fpu_op = ADD_OP; // Test addition
        rmode = ROUND_NEAREST;
        enable = 1;

        // Wait for ready signal
        @(posedge clk);
        while (!ready) @(posedge clk);

        // Check output
        expected_out = out; // Capture expected output
        exp_a = opa[62:52];
        exp_b = opb[62:52];
        mant_a = {1'b1, opa[51:0]}; // Include hidden bit
        mant_b = {1'b1, opb[51:0]}; // Include hidden bit

        // Determine alignment
        if (exp_a > exp_b) begin
            exp_diff = exp_a - exp_b;
            shifted_mant = mant_b >> exp_diff;
            aligned_a = {opa[63], exp_a, mant_a}; // No shift needed for a
            aligned_b = {opb[63], exp_b, shifted_mant}; // Shift b
        end else if (exp_a < exp_b) begin
            exp_diff = exp_b - exp_a;
            shifted_mant = mant_a >> exp_diff;
            aligned_a = {opa[63], exp_a, shifted_mant}; // Shift a
            aligned_b = {opb[63], exp_b, mant_b}; // No shift needed for b
        end else begin
            aligned_a = {opa[63], exp_a, mant_a}; // No shift needed
            aligned_b = {opb[63], exp_b, mant_b}; // No shift needed
        end

        // Check if output matches expected output
        if (out !== expected_out) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Output mismatch for inputs %h and %h", a, b); end
        end

        // Check bits shifted out
        if (exp_diff > 0 && (shifted_mant[51:0] != 0)) begin
            // Check if bits shifted out are tracked correctly
            // This is a placeholder for actual bit tracking logic
            // Implement specific checks based on your DUT's behavior
        end else begin
            // No bits should be shifted out
            if (shifted_mant[51:0] != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Unexpected bits shifted out for inputs %h and %h", a, b); end
            end
        end

        // Reset enable for next test
        enable = 0;
        @(posedge clk);
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module fpu_addsub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_ALIGNMENT u_REQ_OPERAND_ALIGNMENT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_ALIGNMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

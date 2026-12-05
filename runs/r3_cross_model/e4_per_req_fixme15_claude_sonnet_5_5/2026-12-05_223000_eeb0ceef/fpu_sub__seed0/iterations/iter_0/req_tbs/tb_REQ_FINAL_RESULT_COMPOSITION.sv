`timescale 1ns/1ps
module tb_REQ_FINAL_RESULT_COMPOSITION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (6) @(negedge clk);
      #1;
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;

    // shift_equals_55_output: equal operands -> zero result
    apply(64'h4000000000000000, 64'h4000000000000000);
    if (exponent_2 !== 11'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent not zero for shift 55");
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 not zero for equal operands");

    // normal_output / shift_not_55_output: 2.0 - 1.0 = 1.0
    apply(64'h4000000000000000, 64'h3FF0000000000000);
    if (exponent_2 !== 11'd1023)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent wrong for normal output");
    if (diff_2[55] !== 1'b0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] leading zero missing");
    if (diff_2 === 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 zero for nonzero result");
    if (diff_2[54] !== 1'b1)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] normalized MSB missing");

    // shift_not_55: 3.0 - 1.0 = 2.0
    apply(64'h4008000000000000, 64'h3FF0000000000000);
    if (exponent_2 !== 11'd1024)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent wrong for 3-1");
    if (diff_2[55] !== 1'b0 || diff_2[54] !== 1'b1)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] mantissa format wrong for 3-1");

    // normalized_input_denormal_output
    apply(64'h0010000000000000, 64'h000FFFFFFFFFFFFF);
    if (exponent_2 !== 11'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent not zero for denormal output");
    if (diff_2 === 56'd0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal diff_2 is zero");
    if (diff_2[55] !== 1'b0)
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal leading zero missing");

    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
    $finish;
  end
endmodule

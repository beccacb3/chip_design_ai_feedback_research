module tb_REQ_OPERAND_SELECTION;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  localparam LAT = 16; // generous pipeline flush time

  reg s1, s2;
  reg [55:0] d1, d2;
  reg [10:0] e1, e2;

  // Hold operands long enough for the pipeline to flush, then sample at negedge
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (LAT) @(negedge clk);
    end
  endtask

  // Unequal operands: larger-minus-smaller magnitude must not depend on operand order
  task chk_ne(input [63:0] a, input [63:0] b);
    begin
      apply(a, b);
      s1 = sign; d1 = diff_2; e1 = exponent_2;
      apply(b, a);
      s2 = sign; d2 = diff_2; e2 = exponent_2;
      if ((^d1 === 1'bx) || (^e1 === 1'bx) || (s1 === 1'bx))
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on outputs for a-b %h %h", a, b);
      if ((^d2 === 1'bx) || (^e2 === 1'bx) || (s2 === 1'bx))
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on outputs for b-a %h %h", a, b);
      if (d1 !== d2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff differs on swap %h %h (%h vs %h)", a, b, d1, d2);
      if (e1 !== e2)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent differs on swap %h %h (%h vs %h)", a, b, e1, e2);
      if (d1 === 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff zero for unequal operands %h %h", a, b);
      if (a[63] == b[63]) begin
        if (s1 === s2)
          $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign did not flip on swap %h %h", a, b);
      end
    end
  endtask

  task chk_eq(input [63:0] a);
    begin
      apply(a, a);
      if (^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on diff for equal operands %h", a);
      if (diff_2 !== 56'd0)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff nonzero %h", a);
    end
  endtask

  integer i;
  reg [63:0] la [0:7];
  reg [63:0] lb [0:7];

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 3'b001;
    repeat (3) @(negedge clk);
    rst = 0;
    // a>b / a<b pairs (each run in both orders)
    la[0] = 64'h4010000000000000; lb[0] = 64'h3FF0000000000000;
    la[1] = 64'h3FF8000000000000; lb[1] = 64'h3FF4000000000000;
    la[2] = 64'h3FF0000000000000; lb[2] = 64'h4010000000000000;
    la[3] = 64'h3FF2000000000000; lb[3] = 64'h3FFA000000000000;
    la[4] = 64'hC010000000000000; lb[4] = 64'hBFF0000000000000;
    la[5] = 64'hBFF8000000000000; lb[5] = 64'hBFF4000000000000;
    la[6] = 64'hBFF0000000000000; lb[6] = 64'hC010000000000000;
    la[7] = 64'h4340000000000000; lb[7] = 64'h3CB0000000000000;
    for (i = 0; i < 8; i = i + 1)
      chk_ne(la[i], lb[i]);
    // equal operands
    chk_eq(64'h3FF0000000000000);
    chk_eq(64'hBFF8000000000000);
    chk_eq(64'h4123456789ABCDEF);
    $display("PASS: [REQ_OPERAND_SELECTION]");
    $finish;
  end
endmodule

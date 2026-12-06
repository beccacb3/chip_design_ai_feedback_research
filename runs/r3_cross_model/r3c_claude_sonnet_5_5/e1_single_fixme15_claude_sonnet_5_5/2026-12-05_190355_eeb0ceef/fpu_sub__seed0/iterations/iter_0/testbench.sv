module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),.fpu_op(fpu_op),
              .sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(4) @(negedge clk);
    end
  endtask

  integer i;
  reg [63:0] a, b, r;
  reg [51:0] m;
  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    // equal operands
    apply(64'h4000000000000000, 64'h4000000000000000);
    if (^diff_2 === 1'bx) $fatal(1,"FAIL: X on diff_2");
    if (diff_2 !== 56'd0) $fatal(1,"FAIL: equal operands diff nonzero");
    // 2.0 - 1.0
    apply(64'h4000000000000000, 64'h3FF0000000000000);
    if (sign !== 1'b0) $fatal(1,"FAIL: sign 2-1");
    if (diff_2[55] !== 1'b1) $fatal(1,"FAIL: 2-1 not normalized");
    if (exponent_2 !== 11'd1023) $fatal(1,"FAIL: 2-1 exponent");
    // 1.5 - 1.0 = 0.5
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    if (sign !== 1'b0) $fatal(1,"FAIL: sign 1.5-1");
    if (diff_2[55] !== 1'b1) $fatal(1,"FAIL: 1.5-1 not normalized");
    if (exponent_2 !== 11'd1022) $fatal(1,"FAIL: 1.5-1 exponent");
    // 1.0 - 2.0 negative
    apply(64'h3FF0000000000000, 64'h4000000000000000);
    if (sign !== 1'b1) $fatal(1,"FAIL: sign 1-2");
    if (diff_2[55] !== 1'b1) $fatal(1,"FAIL: 1-2 not normalized");
    if (exponent_2 !== 11'd1023) $fatal(1,"FAIL: 1-2 exponent");
    // random: a has larger exponent than b
    for (i=0;i<200;i=i+1) begin
      m = {$random,$random};
      a = {1'b0, 11'd1100, m};
      b = {1'b0, 11'd1000 + ($random & 63), {$random,$random} & 64'h000FFFFFFFFFFFFF};
      apply(a,b);
      if (^{sign,diff_2,exponent_2} === 1'bx) $fatal(1,"FAIL: X output");
      if (sign !== 1'b0) $fatal(1,"FAIL: random sign");
      if (diff_2[55] !== 1'b1) $fatal(1,"FAIL: random not normalized");
      if (exponent_2 > 11'd1100 || exponent_2 < 11'd1090) $fatal(1,"FAIL: random exponent range");
      // swapped gives negative sign
      apply(b,a);
      if (sign !== 1'b1) $fatal(1,"FAIL: random swapped sign");
      if (diff_2[55] !== 1'b1) $fatal(1,"FAIL: swapped not normalized");
    end
    // reset clears
    @(negedge clk); rst=1;
    repeat(3) @(negedge clk);
    if (diff_2 !== 56'd0 || sign !== 1'b0) $fatal(1,"FAIL: reset not clearing");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

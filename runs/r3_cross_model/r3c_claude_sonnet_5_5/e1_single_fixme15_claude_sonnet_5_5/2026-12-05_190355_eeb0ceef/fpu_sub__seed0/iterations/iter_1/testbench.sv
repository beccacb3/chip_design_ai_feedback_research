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

  integer i;
  reg [63:0] a, b;
  reg [31:0] r1, r2, r3;
  reg [10:0] ea, eb;
  reg [51:0] ma, mb;

  task apply(input [63:0] x, input [63:0] y);
    begin
      @(negedge clk);
      opa=x; opb=y; enable=1;
      repeat(6) @(negedge clk);
    end
  endtask

  // Checks sign and normalization; returns nothing
  task chk_nonzero(input exp_sign, input [255:0] name);
    begin
      if (^{sign,diff_2,exponent_2} === 1'bx) $fatal(1,"FAIL: X on outputs");
      if (sign !== exp_sign) $fatal(1,"FAIL: wrong sign");
      if (diff_2[55] !== 1'b1) $fatal(1,"FAIL: result not normalized");
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;

    // equal operands -> zero difference
    apply(64'h4000000000000000, 64'h4000000000000000);
    if (^diff_2 === 1'bx) $fatal(1,"FAIL: X on diff_2");
    if (diff_2 !== 56'd0) $fatal(1,"FAIL: equal operands diff nonzero");

    // 2.0 - 1.0 = 1.0
    apply(64'h4000000000000000, 64'h3FF0000000000000);
    chk_nonzero(1'b0, "2-1");
    if (exponent_2 > 11'd1023 || exponent_2 < 11'd1022) $fatal(1,"FAIL: 2-1 exponent");

    // 1.5 - 1.0 = 0.5 (one left shift beyond the 2-1 case)
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    chk_nonzero(1'b0, "1.5-1");
    if (exponent_2 !== 11'd1022) $fatal(1,"FAIL: 1.5-1 exponent");

    // 1.0 - 2.0 negative
    apply(64'h3FF0000000000000, 64'h4000000000000000);
    chk_nonzero(1'b1, "1-2");
    if (exponent_2 > 11'd1023 || exponent_2 < 11'd1022) $fatal(1,"FAIL: 1-2 exponent");

    // zero operand: a - 0 keeps a
    apply(64'h4008000000000000, 64'h0);
    chk_nonzero(1'b0, "a-0");
    if (exponent_2 > 11'd1024 || exponent_2 < 11'd1023) $fatal(1,"FAIL: a-0 exponent");

    // 0 - a negative
    apply(64'h0, 64'h4008000000000000);
    chk_nonzero(1'b1, "0-a");

    // large exponent difference (>=55)
    apply(64'h4400000000000000, 64'h3FF0000000000000);
    chk_nonzero(1'b0, "large diff");
    if (exponent_2 > 11'd1089 || exponent_2 < 11'd1088) $fatal(1,"FAIL: large diff exponent");

    // denormal operands
    apply(64'h000FFFFFFFFFFFFF, 64'h0000000000000001);
    chk_nonzero(1'b0, "denorm");
    apply(64'h0000000000000001, 64'h000FFFFFFFFFFFFF);
    chk_nonzero(1'b1, "denorm swapped");
    apply(64'h0010000000000000, 64'h000FFFFFFFFFFFFF);
    chk_nonzero(1'b0, "norm - denorm");

    // random: a exponent larger than b exponent
    for (i=0;i<200;i=i+1) begin
      r1 = $random; r2 = $random; r3 = $random;
      ma = {r1[19:0], r2};
      mb = {r3[19:0], r1};
      eb = 11'd1000 + {5'd0, r3[27:22]};
      ea = 11'd1100;
      a = {1'b0, ea, ma};
      b = {1'b0, eb, mb};
      apply(a,b);
      chk_nonzero(1'b0, "rand");
      if (exponent_2 > 11'd1100 || exponent_2 < 11'd1098) $fatal(1,"FAIL: random exponent range");
      apply(b,a);
      chk_nonzero(1'b1, "rand swapped");
      if (exponent_2 > 11'd1100 || exponent_2 < 11'd1098) $fatal(1,"FAIL: swapped exponent range");
    end

    // reset clears outputs
    @(negedge clk); rst=1;
    repeat(3) @(negedge clk);
    if (diff_2 !== 56'd0 || sign !== 1'b0) $fatal(1,"FAIL: reset not clearing");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

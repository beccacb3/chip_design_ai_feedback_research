module tb_REQ_SUBTRACTION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  reg [55:0] d_15m10, d_10m15, d_20m10, d_30m10;
  reg [10:0] e_15m10, e_20m10, e_30m10;
  reg        s_15m10, s_10m15, s_20m10;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Apply operands, wait generous latency, then outputs are sampled by caller
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (8) @(negedge clk);
    end
  endtask

  task check_known(input [255:0] name);
    begin
      if ((^diff_2) === 1'bx || (^exponent_2) === 1'bx || sign === 1'bx || sign === 1'bz)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] X/Z on outputs");
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;

    // equal operands: zero difference
    apply(64'h4008000000000000, 64'h4008000000000000);
    check_known("eq3");
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff not zero");
    apply(64'h3FF0000000000000, 64'h3FF0000000000000);
    check_known("eq1");
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] equal 1.0 diff not zero");
    apply(64'hC014000000000000, 64'hC014000000000000);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] equal negative operands diff not zero");

    // 1.5 - 1.0 positive
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    check_known("a");
    d_15m10 = diff_2; e_15m10 = exponent_2; s_15m10 = sign;
    if (s_15m10 !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 1.5-1.0");
    if (d_15m10 === 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.5-1.0 diff is zero");

    // 1.0 - 1.5: same magnitude, negative sign
    apply(64'h3FF0000000000000, 64'h3FF8000000000000);
    check_known("b");
    d_10m15 = diff_2; s_10m15 = sign;
    if (s_10m15 !== 1'b1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for 1.0-1.5");
    if (d_10m15 !== d_15m10)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.0-1.5 magnitude differs from 1.5-1.0");
    if (exponent_2 !== e_15m10)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 1.0-1.5 exponent differs from 1.5-1.0");

    // 2.0 - 1.0 different exponents, positive
    apply(64'h4000000000000000, 64'h3FF0000000000000);
    check_known("c");
    d_20m10 = diff_2; e_20m10 = exponent_2; s_20m10 = sign;
    if (s_20m10 !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 2.0-1.0");
    if (d_20m10 === 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 2.0-1.0 diff is zero");
    // 2.0-1.0 = 1.0 vs 1.5-1.0 = 0.5: exponent must differ
    if (e_20m10 === e_15m10)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 2.0-1.0 and 1.5-1.0 exponents equal");

    // 3.0 - 1.0 = 2.0: exponent differs from 1.0 result
    apply(64'h4008000000000000, 64'h3FF0000000000000);
    check_known("d");
    d_30m10 = diff_2; e_30m10 = exponent_2;
    if (sign !== 1'b0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for 3.0-1.0");
    if (d_30m10 === 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 3.0-1.0 diff is zero");
    if (e_30m10 === e_20m10)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] 3.0-1.0 exponent equals 2.0-1.0 exponent");
    // exponent increments by one: 0.5->1.0->2.0
    if (e_20m10 !== e_15m10 + 11'd1 || e_30m10 !== e_20m10 + 11'd1)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] exponents not scaling with result magnitude");
    // 1.0 and 2.0 and 0.5 are all powers of two: same normalized mantissa
    if (d_30m10 !== d_20m10 || d_20m10 !== d_15m10)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] normalized mantissas of powers of two differ");

    // Repeat equal operands after non-zero result: diff returns to zero
    apply(64'h4000000000000000, 64'h4000000000000000);
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff not zero after nonzero op");

    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule

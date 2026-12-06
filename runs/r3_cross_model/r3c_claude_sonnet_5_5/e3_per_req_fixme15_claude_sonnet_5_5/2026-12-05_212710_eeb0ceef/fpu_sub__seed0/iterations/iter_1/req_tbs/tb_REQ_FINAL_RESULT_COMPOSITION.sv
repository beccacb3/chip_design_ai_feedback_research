module tb_REQ_FINAL_RESULT_COMPOSITION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),.fpu_op(fpu_op),
              .sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  // Apply operands, hold, and let the pipeline settle
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(10) @(negedge clk);
    end
  endtask

  task fail(input [1023:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s", msg);
    end
  endtask

  integer i;
  reg [63:0] a;
  reg [10:0] e;
  reg [51:0] m;
  reg [55:0] expd;

  initial begin
    repeat(4) @(negedge clk);
    rst=0;
    // shift==55: equal operands -> zero exponent and zero diff
    apply(64'h4008000000000000, 64'h4008000000000000);
    if (exponent_2 !== 11'd0) fail("equal operands exponent_2 not zero");
    if (diff_2 !== 56'd0) fail("equal operands diff_2 not zero");
    apply(64'h0000000000000000, 64'h0000000000000000);
    if (exponent_2 !== 11'd0) fail("zero operands exponent_2 not zero");
    if (diff_2 !== 56'd0) fail("zero operands diff_2 not zero");
    // shift not 55, normal output: a - 0 (shift 0, exponent unchanged)
    for (i=0;i<6;i=i+1) begin
      e = 11'h3FF + (i*37);
      m = 52'h123456789ABCD >> i;
      a = {1'b0, e, m};
      apply(a, 64'd0);
      expd = {1'b0,1'b1,m,2'b00};
      if (exponent_2 !== e) fail("normal exponent_2 mismatch");
      if (diff_2 !== expd) fail("normal diff_2 mismatch");
      if (sign !== 1'b0) fail("normal sign mismatch");
    end
    // normal output with real subtraction: 4.0 - 2.0 = 2.0 (shift 1)
    apply(64'h4010000000000000, 64'h4000000000000000);
    if (diff_2[55] !== 1'b0) fail("diff_2 MSB not zero");
    if (diff_2[54] !== 1'b1) fail("diff_2 not normalized");
    if (exponent_2 !== 11'h400) fail("exponent_2 expected 0x400 for 4.0-2.0");
    if (diff_2[53:0] !== 54'd0) fail("diff_2 mantissa expected zero for 4.0-2.0");
    // 3.0 - 2.0 = 1.0 (large exp 0x400, shift 1)
    apply(64'h4008000000000000, 64'h4000000000000000);
    if (diff_2[55:54] !== 2'b01) fail("3.0-2.0 not normalized");
    if (exponent_2 !== 11'h3FF) fail("3.0-2.0 exponent_2 expected 0x3FF");
    // normalized input, denormal output: result underflows
    apply(64'h0010000000000001, 64'h0010000000000000);
    if (exponent_2 !== 11'd0) fail("denormal output exponent_2 not zero");
    if (diff_2[55] !== 1'b0) fail("denormal diff_2 MSB not zero");
    if (diff_2 === 56'd0) fail("denormal diff_2 should be nonzero");
    apply(64'h0010000000000003, 64'h0010000000000001);
    if (exponent_2 !== 11'd0) fail("denormal2 exponent_2 not zero");
    if (diff_2[55] !== 1'b0) fail("denormal2 diff_2 MSB not zero");
    if (diff_2 === 56'd0) fail("denormal2 diff_2 should be nonzero");
    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
    $finish;
  end
endmodule

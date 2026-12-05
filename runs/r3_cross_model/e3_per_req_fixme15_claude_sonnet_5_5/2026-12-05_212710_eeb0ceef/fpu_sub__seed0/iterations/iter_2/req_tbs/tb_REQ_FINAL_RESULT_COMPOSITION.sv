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

  task fail(input [511:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s", msg);
    end
  endtask

  // Apply operands, hold, and let the pipeline settle
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(12) @(negedge clk);
    end
  endtask

  // Position of leading one in diff_2 (-1 if zero)
  function integer lead_pos(input [55:0] d);
    integer k;
    begin
      lead_pos = -1;
      for (k=0;k<56;k=k+1) if (d[k]) lead_pos = k;
    end
  endfunction

  // Check a subtraction giving a normal result whose true exponent (unbiased+1023) is E.
  // Value-based: exponent_2 + (leadpos-54) must equal E.
  task check_sub_normal(input [63:0] a, input [63:0] b, input integer E);
    integer p;
    integer got;
    begin
      apply(a, b);
      p = lead_pos(diff_2);
      if (diff_2[55] !== 1'b0) fail("diff_2 MSB not zero");
      if (p < 0) fail("diff_2 zero for nonzero difference");
      if (exponent_2 === 11'd0) fail("exponent_2 zero for normal result");
      got = exponent_2 + p - 54;
      if (got !== E) fail("normalized exponent/mantissa inconsistent with true result");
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
    // shift not 55, normal output: a - 0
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
    // real subtractions, value-consistency checks
    check_sub_normal(64'h4010000000000000, 64'h4000000000000000, 11'h400); // 4-2=2
    check_sub_normal(64'h4008000000000000, 64'h4000000000000000, 11'h3FF); // 3-2=1
    check_sub_normal(64'h4000000000000000, 64'h3FF0000000000000, 11'h3FF); // 2-1=1
    check_sub_normal(64'h4014000000000000, 64'h4008000000000000, 11'h400); // 5-3=2
    check_sub_normal(64'h3FF8000000000000, 64'h3FF0000000000000, 11'h3FE); // 1.5-1=0.5
    // normalized input, denormal output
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

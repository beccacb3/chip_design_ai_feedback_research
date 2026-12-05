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

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(6) @(negedge clk);
    end
  endtask

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s", msg);
    end
  endtask

  integer i;
  reg [63:0] a;
  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    // shift==55: equal operands -> zero exponent and zero diff
    apply(64'h4008000000000000, 64'h4008000000000000);
    if (exponent_2 !== 11'd0) fail("equal operands exponent_2 not zero");
    if (diff_2 !== 56'd0) fail("equal operands diff_2 not zero");
    apply(64'h0000000000000000, 64'h0000000000000000);
    if (exponent_2 !== 11'd0) fail("zero operands exponent_2 not zero");
    // normal output, shift not 55: a - 0
    for (i=0;i<6;i=i+1) begin
      a = {1'b0, 11'h3FF + i[10:0]*11'd37, 52'h0} | (64'h123456789ABCD >> i);
      apply(a, 64'd0);
      if (exponent_2 !== a[62:52]) fail("normal exponent_2 mismatch");
      if (diff_2 !== {1'b0,1'b1,a[51:0],2'b00}) fail("normal diff_2 mismatch");
      if (sign !== 1'b0) fail("normal sign mismatch");
    end
    // normal output with nontrivial subtraction: leading bits
    apply(64'h4010000000000000, 64'h4000000000000000);
    if (diff_2[55] !== 1'b0) fail("diff_2 MSB not zero");
    if (diff_2[54] !== 1'b1) fail("diff_2 not normalized");
    if (exponent_2 === 11'd0) fail("exponent_2 unexpectedly zero");
    // normalized input, denormal output: result underflows
    apply(64'h0010000000000001, 64'h0010000000000000);
    if (exponent_2 !== 11'd0) fail("denormal output exponent_2 not zero");
    if (diff_2[55] !== 1'b0) fail("denormal diff_2 MSB not zero");
    if (diff_2 === 56'd0) fail("denormal diff_2 should be nonzero");
    apply(64'h0010000000000003, 64'h0010000000000001);
    if (exponent_2 !== 11'd0) fail("denormal2 exponent_2 not zero");
    if (diff_2 === 56'd0) fail("denormal2 diff_2 should be nonzero");
    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
    $finish;
  end
endmodule

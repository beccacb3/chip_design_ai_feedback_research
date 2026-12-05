module tb_REQ_OPERAND_DECOMPOSITION;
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

  task automatic check(input [63:0] a, input [63:0] b, input [255:0] name);
    begin
      if (dut.exponent_a !== a[62:52]) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch got %h exp %h", dut.exponent_a, a[62:52]);
      if (dut.exponent_b !== b[62:52]) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch got %h exp %h", dut.exponent_b, b[62:52]);
      if (dut.mantissa_a !== a[51:0]) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch got %h exp %h", dut.mantissa_a, a[51:0]);
      if (dut.mantissa_b !== b[51:0]) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch got %h exp %h", dut.mantissa_b, b[51:0]);
    end
  endtask

  task automatic apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      @(negedge clk);
      @(negedge clk);
      check(a, b, "en");
    end
  endtask

  reg [63:0] va [0:11];
  reg [63:0] vb [0:11];
  integer i;
  reg [63:0] pa, pb;

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    va[0] = 64'h3FF0000000000000; vb[0] = 64'h4000000000000000;
    va[1] = 64'h400921FB54442D18; vb[1] = 64'h3FE0000000000001;
    va[2] = 64'h0000000000000001; vb[2] = 64'h000FFFFFFFFFFFFF;
    va[3] = 64'h000123456789ABCD; vb[3] = 64'h3FF0000000000000;
    va[4] = 64'h0000000000000000; vb[4] = 64'h3FF8000000000000;
    va[5] = 64'h4008000000000000; vb[5] = 64'h0000000000000000;
    va[6] = 64'h0000000000000000; vb[6] = 64'h0000000000000000;
    va[7] = 64'hFFFFFFFFFFFFFFFF; vb[7] = 64'h7FFFFFFFFFFFFFFF;
    va[8] = 64'h8000000000000000; vb[8] = 64'h800FFFFFFFFFFFFF;
    va[9] = 64'hC010000000000000; vb[9] = 64'h4010000000000000;
    va[10] = 64'h7FF0000000000000; vb[10] = 64'h0008000000000000;
    va[11] = 64'h5555555555555555; vb[11] = 64'hAAAAAAAAAAAAAAAA;
    for (i = 0; i < 12; i = i + 1) apply(va[i], vb[i]);
    for (i = 0; i < 30; i = i + 1)
      apply({$random, $random}, {$random, $random});

    // disabled: registers must hold
    pa = 64'h4014000000000003; pb = 64'h0000000000000007;
    apply(pa, pb);
    @(negedge clk);
    enable = 0; opa = 64'h7FE123456789ABCD; opb = 64'h1230000000000009;
    repeat (3) @(negedge clk);
    check(pa, pb, "dis");

    // re-enable captures new values
    apply(64'h7FE123456789ABCD, 64'h1230000000000009);

    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    $finish;
  end
endmodule

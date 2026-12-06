module tb_REQ_SIGN_DETERMINATION;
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

  function exp_sign(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agtb;
    begin
      agtb = (a[62:52] > b[62:52]) ||
             (a[62:52] == b[62:52] && a[51:0] >= b[51:0]);
      if (agtb) exp_sign = a[63];
      else exp_sign = (~b[63]) ^ (op == 3'b000);
    end
  endfunction

  task check(input [63:0] a, input [63:0] b, input [2:0] op);
    reg e;
    begin
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      @(posedge clk);
      #1;
      e = exp_sign(a, b, op);
      if (sign !== e)
        $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d exp=%b got=%b",
               a, b, op, e, sign);
    end
  endtask

  task all_ops(input [63:0] a, input [63:0] b);
    integer k;
    begin
      for (k = 0; k < 8; k = k + 1) check(a, b, k[2:0]);
    end
  endtask

  integer i;
  reg [63:0] ra, rb;
  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);
    @(negedge clk); rst = 0;

    // a > b, positive/negative opa, various b signs
    all_ops(64'h4000000000000000, 64'h3FF0000000000000);
    all_ops(64'hC000000000000000, 64'h3FF0000000000000);
    all_ops(64'h4000000000000000, 64'hBFF0000000000000);
    all_ops(64'hC000000000000000, 64'hBFF0000000000000);
    // equal magnitude (a>=b)
    all_ops(64'h3FF0000000000000, 64'h3FF0000000000000);
    all_ops(64'hBFF0000000000000, 64'h3FF0000000000000);
    // same exponent, mantissa compare
    all_ops(64'h3FF0000000000002, 64'h3FF0000000000001);
    all_ops(64'h3FF0000000000001, 64'h3FF0000000000002);
    all_ops(64'hBFF0000000000001, 64'hBFF0000000000002);
    // a < b, b positive/negative
    all_ops(64'h3FF0000000000000, 64'h4000000000000000);
    all_ops(64'hBFF0000000000000, 64'h4000000000000000);
    all_ops(64'h3FF0000000000000, 64'hC000000000000000);
    all_ops(64'hBFF0000000000000, 64'hC000000000000000);
    // zeros and denormals
    all_ops(64'h0, 64'h0);
    all_ops(64'h0, 64'h0000000000000001);
    all_ops(64'h8000000000000000, 64'h0000000000000001);
    all_ops(64'h0000000000000001, 64'h8000000000000000);

    // random
    for (i = 0; i < 400; i = i + 1) begin
      ra = {$random, $random};
      rb = {$random, $random};
      if (i % 3 == 0) rb[62:52] = ra[62:52];
      check(ra, rb, $random);
    end

    $display("PASS: [REQ_SIGN_DETERMINATION]");
    $finish;
  end
endmodule

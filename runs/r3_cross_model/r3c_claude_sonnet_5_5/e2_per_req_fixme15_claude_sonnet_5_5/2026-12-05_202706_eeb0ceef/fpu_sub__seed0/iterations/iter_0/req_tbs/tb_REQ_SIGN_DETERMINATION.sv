module tb_REQ_SIGN_DETERMINATION;
  reg clk = 0;
  reg rst = 1;
  reg enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  function exp_sign(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agteb;
    begin
      agteb = (a[62:0] >= b[62:0]);
      if (agteb) exp_sign = a[63];
      else exp_sign = (~b[63]) ^ (op == 3'b000);
    end
  endfunction

  task run(input [63:0] a, input [63:0] b, input [2:0] op);
    reg e;
    integer i;
    begin
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      for (i = 0; i < 4; i = i + 1) @(negedge clk);
      e = exp_sign(a, b, op);
      if (sign !== e)
        $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d sign=%b expected=%b",
               a, b, op, sign, e);
    end
  endtask

  integer k;
  reg [63:0] ra, rb;
  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    // a > b, positive and negative opa
    run(64'h4000_0000_0000_0000, 64'h3FF0_0000_0000_0000, 3'd0);
    run(64'hC000_0000_0000_0000, 64'h3FF0_0000_0000_0000, 3'd0);
    run(64'hC000_0000_0000_0000, 64'hBFF0_0000_0000_0000, 3'd1);
    run(64'h4000_0000_0000_0000, 64'hBFF0_0000_0000_0000, 3'd2);
    // equal operands
    run(64'h4000_0000_0000_0000, 64'h4000_0000_0000_0000, 3'd0);
    run(64'hC000_0000_0000_0000, 64'hC000_0000_0000_0000, 3'd0);
    // a < b, subtraction, both b signs
    run(64'h3FF0_0000_0000_0000, 64'h4000_0000_0000_0000, 3'd0);
    run(64'h3FF0_0000_0000_0000, 64'hC000_0000_0000_0000, 3'd0);
    run(64'hBFF0_0000_0000_0000, 64'h4000_0000_0000_0000, 3'd0);
    // a < b, other ops, both b signs
    for (k = 1; k < 8; k = k + 1) begin
      run(64'h3FF0_0000_0000_0000, 64'h4000_0000_0000_0000, k[2:0]);
      run(64'h3FF0_0000_0000_0000, 64'hC000_0000_0000_0000, k[2:0]);
      run(64'hBFF0_0000_0000_0000, 64'hC008_0000_0000_0000, k[2:0]);
    end
    // same exponent, mantissa decides
    run(64'h3FF0_0000_0000_0001, 64'h3FF0_0000_0000_0002, 3'd0);
    run(64'h3FF0_0000_0000_0003, 64'h3FF0_0000_0000_0002, 3'd0);
    run(64'h3FF0_0000_0000_0001, 64'hBFF0_0000_0000_0002, 3'd3);
    // zero and denormal
    run(64'h0, 64'h0, 3'd0);
    run(64'h0, 64'h8000_0000_0000_0001, 3'd0);
    run(64'h8000_0000_0000_0001, 64'h0000_0000_0000_0002, 3'd5);
    // random
    for (k = 0; k < 300; k = k + 1) begin
      ra = {$urandom, $urandom};
      rb = {$urandom, $urandom};
      if (k % 3 == 0) rb[62:52] = ra[62:52];
      run(ra, rb, $urandom % 8);
    end
    $display("PASS: [REQ_SIGN_DETERMINATION]");
    $finish;
  end
endmodule

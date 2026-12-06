module tb_REQ_OPERAND_COMPARISON;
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

  task automatic check(input [63:0] a, input [63:0] b, input string name);
    reg gte;
    reg exp_sign;
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (3) @(posedge clk);
      #1;
      gte = (a[62:0] >= b[62:0]);
      exp_sign = gte ? a[63] : !b[63];
      if (sign !== exp_sign)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s: sign=%b expected=%b", name, sign, exp_sign);
    end
  endtask

  task automatic both(input [10:0] ea, input [51:0] ma,
                      input [10:0] eb, input [51:0] mb, input string name);
    begin
      check({1'b0, ea, ma}, {1'b0, eb, mb}, name);
      check({1'b1, ea, ma}, {1'b1, eb, mb}, name);
    end
  endtask

  integer i;
  reg [10:0] e;
  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);
    @(negedge clk); rst = 0;

    both(11'h401, 52'h0, 11'h400, 52'hFFFFF, "exp a greater");
    both(11'h7FE, 52'h1, 11'h001, 52'h5, "exp a much greater");
    both(11'h400, 52'h0, 11'h400, 52'h0, "exp equal man equal");
    both(11'h3FF, 52'hFFFFF, 11'h400, 52'h0, "exp a less");
    both(11'h001, 52'h5, 11'h7FE, 52'h1, "exp a much less");
    both(11'h400, 52'h10, 11'h400, 52'h0F, "eq exp man a greater");
    both(11'h400, 52'h0F, 11'h400, 52'h10, "eq exp man a less");
    both(11'h400, 52'hABCDEF, 11'h400, 52'hABCDEF, "eq exp man equal");
    both(11'h000, 52'h2, 11'h000, 52'h1, "denorm a greater");
    both(11'h000, 52'h1, 11'h000, 52'h2, "denorm a less");
    both(11'h000, 52'h1, 11'h000, 52'h1, "denorm equal");
    both(11'h400, 52'h8000000000000, 11'h400, 52'h7FFFFFFFFFFFF, "msb man greater");

    for (i = 0; i < 20; i = i + 1) begin
      e = 11'h100 + i;
      both(e, 52'h123 + i, e, 52'h123, "loop eq exp");
      both(e, 52'h123, e + 11'd1, 52'h0, "loop exp less");
      both(e + 11'd1, 52'h0, e, 52'hFFF, "loop exp greater");
    end

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    $finish;
  end
endmodule

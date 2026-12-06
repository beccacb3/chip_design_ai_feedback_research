module tb_REQ_FINAL_RESULT_COMPOSITION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk=~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk); opa=a; opb=b; enable=1;
      repeat(6) @(posedge clk);
      #1;
    end
  endtask

  function [5:0] lzc55(input [54:0] d);
    integer k; reg found;
    begin
      lzc55=55; found=0;
      for (k=54;k>=0;k=k-1)
        if (!found && d[k]) begin lzc55=54-k; found=1; end
    end
  endfunction

  task check_normal(input [63:0] a, input [63:0] b);
    reg [52:0] ma, mb;
    reg [54:0] sub, df, dfs;
    reg [10:0] ea, eb, ediff;
    reg [5:0] sh;
    reg [10:0] expct;
    reg [55:0] dexp;
    begin
      apply(a,b);
      ea=a[62:52]; eb=b[62:52];
      ma={1'b1,a[51:0]}; mb={1'b1,b[51:0]};
      ediff=ea-eb;
      sub=({mb,2'b0})>>ediff;
      df={ma,2'b0}-sub;
      sh=lzc55(df);
      expct=ea-sh;
      dfs=df<<sh;
      dexp={1'b0,dfs};
      if (exponent_2!==expct)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 %h exp %h",exponent_2,expct);
      if (diff_2!==dexp)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 %h exp %h",diff_2,dexp);
      if (sign!==a[63])
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] sign mismatch");
    end
  endtask

  task check_zero(input [63:0] a, input [63:0] b);
    begin
      apply(a,b);
      if (exponent_2!==11'd0)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 not zero for shift 55");
      if (diff_2!==56'd0)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 not zero for shift 55");
    end
  endtask

  task check_denorm(input [63:0] a, input [63:0] b);
    begin
      apply(a,b);
      if (exponent_2!==11'd0)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal output exponent not zero");
      if (diff_2===56'd0 || ^diff_2===1'bx)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] denormal output diff_2 zero/X");
    end
  endtask

  integer i;
  reg [63:0] a, b;
  reg [10:0] ea_t, eb_t;
  reg [51:0] ma_t, mb_t;
  reg [63:0] tmp;
  initial begin
    opa=0; opb=0;
    repeat(3) @(posedge clk);
    @(negedge clk); rst=0;

    check_normal(64'h4010000000000000, 64'h3FF0000000000000);
    check_normal(64'h4000000000000000, 64'h3FF8000000000000);
    check_normal(64'h3FF8000000000000, 64'h3FF0000000000000);
    check_normal(64'h4024000000000000, 64'h4000000000000000);
    for (i=0;i<20;i=i+1) begin
      ea_t = 11'd1030;
      eb_t = 11'd1020 + (i % 10);
      tmp  = 64'h1234567 * i;
      ma_t = tmp[51:0];
      tmp  = 64'h0ABCDEF123 * i;
      mb_t = tmp[51:0];
      a = {1'b0, ea_t, ma_t};
      b = {1'b0, eb_t, mb_t};
      check_normal(a,b);
    end

    // shift == 55
    check_zero(64'h4008000000000000, 64'h4008000000000000);
    check_zero(64'h3FF0000000000000, 64'h3FF0000000000000);
    check_zero(64'hC008000000000000, 64'hC008000000000000);

    // normalized input, denormal output
    check_denorm(64'h0010000000000000, 64'h000FFFFFFFFFFFFF);
    check_denorm(64'h0010000000000001, 64'h0010000000000000);

    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
    $finish;
  end
endmodule

module tb_REQ_MANTISSA_ALIGNMENT;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  task automatic check(input [63:0] a, input [63:0] b, input [255:0] name);
    reg [10:0] ea, eb, el, es;
    reg [51:0] ma, mb, ml, ms;
    reg agt, ln, sn, snz, lns_d;
    reg [54:0] mi, su, sh, sh3, df;
    reg [10:0] ed, ex;
    reg [55:0] d1, exp_d;
    integer k, n;
    begin
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = (ea>eb) || (ea==eb && ma>=mb);
      el = agt?ea:eb; es = agt?eb:ea;
      ml = agt?ma:mb; ms = agt?mb:ma;
      ln = |el; sn = |es;
      snz = sn | (|ms);
      lns_d = ln & ~sn;
      mi = {ln, ml, 2'b00};
      su = {sn, ms, 2'b00};
      ed = el - es;
      if (lns_d) ed = ed - 1;
      sh = su >> ed;
      sh3 = (sh==0 && snz) ? 55'd1 : sh;
      df = mi - sh3;
      d1 = {df, 1'b0};
      n = 0;
      for (k=0;k<55;k=k+1) if (d1[55]==0 && n<55 && d1!=0) begin d1=d1<<1; n=n+1; end
      exp_d = d1;
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat (6) @(negedge clk);
      if (diff_2 !== exp_d)
        $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %0s diff_2 got %h exp %h", name, diff_2, exp_d);
    end
  endtask

  initial begin
    opa=0; opb=0;
    repeat (2) @(negedge clk);
    rst=0;
    // both normalized
    check({1'b0,11'd1030,52'h5000000000000},{1'b0,11'd1028,52'h3000000000000},"both_norm");
    check({1'b0,11'd1025,52'h0000000000001},{1'b0,11'd1024,52'hFFFFFFFFFFFFF},"both_norm2");
    // large denormal (both denormal)
    check({1'b0,11'd0,52'h8000000000000},{1'b0,11'd0,52'h2000000000000},"large_denorm");
    // small denormal
    check({1'b0,11'd1,52'h4000000000000},{1'b0,11'd0,52'h2000000000000},"small_denorm");
    check({1'b0,11'd5,52'h0000000000000},{1'b0,11'd0,52'h0000000000100},"small_denorm2");
    // shift makes subtrahend zero
    check({1'b0,11'd1200,52'h4000000000000},{1'b0,11'd1000,52'h0000000000001},"shift_zero");
    check({1'b0,11'd1200,52'h0000000000000},{1'b0,11'd100,52'h8000000000000},"shift_zero2");
    // shift does not zero
    check({1'b0,11'd1030,52'h0000000000000},{1'b0,11'd1029,52'h0000000000000},"no_zero1");
    check({1'b0,11'd1030,52'hABCDE12345678},{1'b0,11'd1020,52'h1234567890ABC},"no_zero2");
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    $finish;
  end
endmodule

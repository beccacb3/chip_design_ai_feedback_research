module tb_REQ_MANTISSA_ALIGNMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Reference model: align, subtract, normalize (MSB of 55-bit datapath = bit 54)
  function automatic [55:0] model(input [63:0] a, input [63:0] b);
    reg [10:0] ea, eb, el, es;
    reg [51:0] ma, mb, ml, ms;
    reg agt, ln, sn, snz, lns_d;
    reg [54:0] mi, su, sh, sh3;
    reg [55:0] d;
    reg [10:0] ed;
    integer n;
    begin
      ea = a[62:52]; eb = b[62:52];
      ma = a[51:0];  mb = b[51:0];
      agt = (ea > eb) || (ea == eb && ma >= mb);
      el = agt ? ea : eb;  es = agt ? eb : ea;
      ml = agt ? ma : mb;  ms = agt ? mb : ma;
      ln = |el;  sn = |es;
      snz = sn | (|ms);
      lns_d = ln & ~sn;
      mi = {ln, ml, 2'b00};
      su = {sn, ms, 2'b00};
      ed = el - es;
      if (lns_d) ed = ed - 11'd1;
      sh = su >> ed;
      sh3 = ((sh == 55'd0) && snz) ? 55'd1 : sh;
      d = {1'b0, mi} - {1'b0, sh3};
      n = 0;
      while (d != 56'd0 && d[54] == 1'b0 && n < 55 && n < el) begin
        d = d << 1;
        n = n + 1;
      end
      model = d;
    end
  endfunction

  task automatic check(input [63:0] a, input [63:0] b, input [127:0] name);
    reg [55:0] exp_d;
    begin
      exp_d = model(a, b);
      @(negedge clk);
      enable = 0;
      opa = a; opb = b;
      @(negedge clk);
      enable = 1;
      repeat (12) @(negedge clk);
      if ((^diff_2) === 1'bx || (^sign) === 1'bx || (^exponent_2) === 1'bx)
        $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %0s outputs contain X/Z", name);
      if (diff_2 !== exp_d)
        $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %0s diff_2 got %h exp %h", name, diff_2, exp_d);
    end
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // both normalized (no normalization shift needed)
    check({1'b0,11'd1030,52'h5000000000000},{1'b0,11'd1028,52'h3000000000000},"both_norm");
    check({1'b0,11'd1025,52'h0000000000001},{1'b0,11'd1024,52'hFFFFFFFFFFFFF},"both_norm2");
    check({1'b0,11'd1030,52'h0000000000000},{1'b0,11'd1030,52'h0000000000000},"both_norm_equal");
    // large denormal (both denormal)
    check({1'b0,11'd0,52'h8000000000000},{1'b0,11'd0,52'h2000000000000},"large_denorm");
    // small denormal
    check({1'b0,11'd1,52'h4000000000000},{1'b0,11'd0,52'h2000000000000},"small_denorm");
    check({1'b0,11'd5,52'h0000000000000},{1'b0,11'd0,52'h0000000000100},"small_denorm2");
    // shift makes subtrahend zero (smaller nonzero -> substitute 1)
    check({1'b0,11'd1200,52'h4000000000000},{1'b0,11'd1000,52'h0000000000001},"shift_zero");
    check({1'b0,11'd1200,52'h0000000000000},{1'b0,11'd100,52'h8000000000000},"shift_zero2");
    // shift does not zero subtrahend
    check({1'b0,11'd1030,52'h0000000000000},{1'b0,11'd1029,52'h0000000000000},"no_zero1");
    check({1'b0,11'd1030,52'hABCDE12345678},{1'b0,11'd1020,52'h1234567890ABC},"no_zero2");
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    $finish;
  end
endmodule

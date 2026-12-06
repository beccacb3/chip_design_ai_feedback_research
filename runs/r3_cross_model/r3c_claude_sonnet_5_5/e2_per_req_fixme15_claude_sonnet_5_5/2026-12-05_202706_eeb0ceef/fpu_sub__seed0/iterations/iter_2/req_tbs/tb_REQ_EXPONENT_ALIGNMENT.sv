module tb_REQ_EXPONENT_ALIGNMENT;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Model: mantissa = {0, hidden, frac, 2'b00}; hidden at bit 54.
  // shift = exp diff (minus 1 if large normal and small denormal).
  task automatic run(input [63:0] a, input [63:0] b, input [127:0] name);
    reg [63:0] big, sm;
    reg [10:0] eb, es, expe;
    reg [55:0] mb, ms, d;
    integer sh, ls;
    begin
      if (a[62:0] >= b[62:0]) begin big=a; sm=b; end else begin big=b; sm=a; end
      eb = big[62:52]; es = sm[62:52];
      sh = eb - es;
      if (eb != 0 && es == 0) sh = sh - 1;
      mb = {1'b0, (eb!=0), big[51:0], 2'b00};
      ms = {1'b0, (es!=0), sm[51:0], 2'b00};
      if (sh >= 56) ms = 56'd0; else ms = ms >> sh;
      d = mb - ms;
      ls = 0;
      if (d != 0) begin
        while (d[54] == 1'b0) begin d = d << 1; ls = ls + 1; end
      end
      @(negedge clk);
      opa = a; opb = b; enable = 1; fpu_op = 3'd0;
      repeat (12) @(negedge clk);
      if (d != 0 && ls < eb) begin
        expe = eb - ls;
        if (exponent_2 !== expe)
          $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %0s exponent got %0h exp %0h", name, exponent_2, expe);
        if (diff_2[55:3] !== d[55:3])
          $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %0s diff got %0h exp %0h", name, diff_2, d);
      end else if (d == 0 && eb != 0) begin
        if (diff_2 !== 56'd0)
          $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %0s diff expected zero got %0h", name, diff_2);
      end
    end
  endtask

  integer k;
  reg [63:0] va, vb;
  initial begin
    enable = 0;
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // normal exponent difference
    run({1'b0,11'd1030,52'h8000000000000}, {1'b0,11'd1028,52'h0000000000000}, "normal1");
    run({1'b0,11'd1100,52'hABCDE00000000}, {1'b0,11'd1097,52'h1234500000000}, "normal2");
    run({1'b0,11'd1023,52'h0}, {1'b0,11'd1022,52'h0}, "normal3");
    run({1'b0,11'd1030,52'h0}, {1'b0,11'd1029,52'h0}, "normal4");
    run({1'b0,11'd500,52'hFFFF000000000}, {1'b0,11'd498,52'h0}, "normal5");
    // equal exponents
    run({1'b0,11'd1023,52'h8000000000000}, {1'b0,11'd1023,52'h4000000000000}, "eq1");
    run({1'b0,11'd1023,52'hFFFFF00000000}, {1'b0,11'd1023,52'hFFFFE00000000}, "eq2");
    run({1'b0,11'd700,52'h1000000000000}, {1'b0,11'd700,52'h0000000000000}, "eq3");
    run({1'b0,11'd700,52'h5555555555555}, {1'b0,11'd700,52'h5555555555555}, "eq_same");
    // large normal, small denormal (shift = diff - 1)
    run({1'b0,11'd2,52'h0000000000000}, {1'b0,11'd0,52'h8000000000000}, "lnsd1");
    run({1'b0,11'd1,52'h0000000000000}, {1'b0,11'd0,52'hC000000000000}, "lnsd2");
    run({1'b0,11'd3,52'h4000000000000}, {1'b0,11'd0,52'h8000000000000}, "lnsd3");
    run({1'b0,11'd1,52'hF000000000000}, {1'b0,11'd0,52'h4000000000000}, "lnsd4");
    run({1'b0,11'd5,52'h8000000000000}, {1'b0,11'd0,52'hFFFFF00000000}, "lnsd5");
    run({1'b0,11'd100,52'h0000000000000}, {1'b0,11'd0,52'hFFFFFFFFFFFFF}, "lnsd6");
    // swapped operand order
    run({1'b0,11'd1028,52'h0}, {1'b0,11'd1030,52'h8000000000000}, "swap");
    for (k=0;k<8;k=k+1) begin
      va = {1'b0, 11'd1040, 52'h0};
      va[51:40] = k[11:0];
      vb = {1'b0, 11'd1040 - k[10:0] - 11'd1, 52'h5555500000000};
      run(va, vb, "sweep");
    end
    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule

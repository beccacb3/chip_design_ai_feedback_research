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

  task automatic run(input [63:0] a, input [63:0] b, input [255:0] name);
    reg [63:0] big, sm;
    reg [10:0] eb, es, eeb, ees;
    reg [55:0] mb, ms, d;
    integer sh, ls, i;
    reg [10:0] expe;
    reg exp_sign;
    begin
      exp_sign = !(a >= b);
      if (a >= b) begin big=a; sm=b; end else begin big=b; sm=a; end
      eb = big[62:52]; es = sm[62:52];
      eeb = (eb==0) ? 11'd1 : eb;
      ees = (es==0) ? 11'd1 : es;
      sh = eeb - ees;
      mb = {1'b0, (eb!=0), big[51:0], 2'b00};
      ms = {1'b0, (es!=0), sm[51:0], 2'b00};
      ms = ms >> sh;
      d = mb - ms;
      ls = 0;
      if (d != 0) begin
        while (d[55] == 1'b0) begin d = d << 1; ls = ls + 1; end
        // normalized: MSB at bit 55
      end
      // drive
      @(negedge clk);
      opa = a; opb = b; enable = 1; fpu_op = 3'd1;
      repeat (6) @(negedge clk);
      if (d != 0) begin
        expe = eeb - ls;
        if (exponent_2 !== expe)
          $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %0s exponent got %0h exp %0h", name, exponent_2, expe);
        if (diff_2[55:2] !== d[55:2])
          $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %0s diff got %0h exp %0h", name, diff_2, d);
        if (sign !== exp_sign)
          $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %0s sign got %0b exp %0b", name, sign, exp_sign);
      end
    end
  endtask

  integer k;
  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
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
    run({1'b0,11'd0,52'h8000000000000}, {1'b0,11'd0,52'h4000000000000}, "eq_denorm");
    // large normal, small denormal (diff adjusted by 1)
    run({1'b0,11'd2,52'h0000000000000}, {1'b0,11'd0,52'h8000000000000}, "lnsd1");
    run({1'b0,11'd1,52'h0000000000000}, {1'b0,11'd0,52'hC000000000000}, "lnsd2");
    run({1'b0,11'd3,52'h4000000000000}, {1'b0,11'd0,52'h8000000000000}, "lnsd3");
    run({1'b0,11'd1,52'hF000000000000}, {1'b0,11'd0,52'h4000000000000}, "lnsd4");
    // swapped operand order
    run({1'b0,11'd1028,52'h0}, {1'b0,11'd1030,52'h8000000000000}, "swap");
    for (k=0;k<8;k=k+1)
      run({1'b0,11'd1040,52'h0}|({52'd0,k[3:0]}<<40), {1'b0,11'd1040-k[10:0]-11'd1,52'h5555500000000}, "sweep");
    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule

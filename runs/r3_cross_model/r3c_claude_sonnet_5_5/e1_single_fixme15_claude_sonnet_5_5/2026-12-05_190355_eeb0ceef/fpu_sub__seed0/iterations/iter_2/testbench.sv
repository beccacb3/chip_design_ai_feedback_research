module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),.fpu_op(fpu_op),
              .sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  integer i, k;
  reg [63:0] a, b;
  reg [31:0] r1, r2, r3;
  reg [10:0] ea, eb;
  reg [51:0] ma, mb;

  // Apply operands, hold several cycles, then sample away from the posedge
  task apply(input [63:0] x, input [63:0] y);
    begin
      @(negedge clk);
      opa=x; opb=y; enable=1;
      repeat(8) @(negedge clk);
    end
  endtask

  // Independent value-based check of the current outputs for operands x,y
  task check(input [63:0] x, input [63:0] y);
    integer exa, exb, emin, E, u;
    reg [127:0] MA, MB, D, Dv, Vv, err, tol;
    reg exp_sign, big_diff;
    begin
      if (^{sign,diff_2,exponent_2} === 1'bx) $fatal(1,"FAIL: X on outputs");
      exa = (x[62:52]==0) ? 1 : x[62:52];
      exb = (y[62:52]==0) ? 1 : y[62:52];
      emin = (exa<exb) ? exa : exb;
      MA = {75'd0, (x[62:52]!=0), x[51:0]};
      MB = {75'd0, (y[62:52]!=0), y[51:0]};
      MA = MA << (3 + exa - emin);
      MB = MB << (3 + exb - emin);
      big_diff = ((exa>exb)?(exa-exb):(exb-exa)) > 3;
      exp_sign = (MA < MB);
      D = exp_sign ? (MB-MA) : (MA-MB);
      E = exponent_2;
      if (D == 0) begin
        if (diff_2 !== 56'd0) $fatal(1,"FAIL: equal operands diff nonzero");
      end else begin
        if (sign !== exp_sign) $fatal(1,"FAIL: wrong sign");
        // Normalized unless exponent limited
        if (diff_2[55] !== 1'b1 && E > 1) $fatal(1,"FAIL: result not normalized");
        if (diff_2 === 56'd0) $fatal(1,"FAIL: zero diff for nonzero result");
        u = (E < emin) ? E : emin;
        Dv = D << (emin-u);
        Vv = {72'd0, diff_2} << (E-u);
        err = (Dv > Vv) ? (Dv-Vv) : (Vv-Dv);
        tol = big_diff ? (128'd16 << (E-u)) : 128'd0;
        if (err > tol) $fatal(1,"FAIL: value mismatch a=%h b=%h diff=%h exp=%0d", x, y, diff_2, E);
      end
    end
  endtask

  task run(input [63:0] x, input [63:0] y);
    begin
      apply(x,y);
      check(x,y);
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;

    run(64'h4000000000000000, 64'h4000000000000000); // equal
    run(64'h4000000000000000, 64'h3FF0000000000000); // 2-1
    run(64'h3FF8000000000000, 64'h3FF0000000000000); // 1.5-1
    run(64'h3FF0000000000000, 64'h4000000000000000); // 1-2
    run(64'h4008000000000000, 64'h0);                // a-0
    run(64'h0, 64'h4008000000000000);                // 0-a
    run(64'h0, 64'h0);                               // 0-0
    run(64'h4400000000000000, 64'h3FF0000000000000); // large exp diff
    run(64'h3FF0000000000000, 64'h4400000000000000);
    run(64'h000FFFFFFFFFFFFF, 64'h0000000000000001); // denormals
    run(64'h0000000000000001, 64'h000FFFFFFFFFFFFF);
    run(64'h0010000000000000, 64'h000FFFFFFFFFFFFF); // norm - denorm
    run(64'h000FFFFFFFFFFFFF, 64'h0010000000000000);
    run(64'h3FF0000000000001, 64'h3FF0000000000000); // tiny diff, deep shift
    run(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF);

    for (i=0;i<200;i=i+1) begin
      r1 = $random; r2 = $random; r3 = $random;
      ma = {r1[19:0], r2};
      mb = {r3[19:0], r1};
      k = r3[27:22] % 40;
      ea = 11'd1100;
      eb = 11'd1100 - k[10:0];
      a = {1'b0, ea, ma};
      b = {1'b0, eb, mb};
      run(a,b);
      run(b,a);
      // equal exponent, random mantissas
      b = {1'b0, ea, mb};
      run(a,b);
      run(b,a);
    end

    // reset clears outputs
    @(negedge clk); rst=1;
    repeat(3) @(negedge clk);
    if (diff_2 !== 56'd0 || sign !== 1'b0) $fatal(1,"FAIL: reset not clearing");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

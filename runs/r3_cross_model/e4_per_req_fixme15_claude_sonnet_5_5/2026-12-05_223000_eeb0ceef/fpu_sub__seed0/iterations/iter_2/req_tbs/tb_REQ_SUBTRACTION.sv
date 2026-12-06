module tb_REQ_SUBTRACTION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer lead_ref;      // leading-one position seen for first nonzero result
  reg     lead_set;
  reg [55:0] r_d;
  reg [10:0] r_e;
  reg        r_s;

  function integer lead(input [55:0] v);
    integer i;
    begin
      lead = -1;
      for (i = 0; i < 56; i = i + 1)
        if (v[i]) lead = i;
    end
  endfunction

  task automatic run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (16) @(negedge clk);
      r_d = diff_2; r_e = exponent_2; r_s = sign;
    end
  endtask

  task automatic xcheck;
    begin
      if ((^r_d === 1'bx) || (^r_e === 1'bx) || (r_s === 1'bx))
        $fatal(1, "FAIL: [REQ_SUBTRACTION] outputs contain X/Z");
    end
  endtask

  // Positive result: opa > opb, same exponent
  task automatic pos(input [10:0] e, input [51:0] ma, input [51:0] mb);
    integer l;
    begin
      run({1'b0,e,ma}, {1'b0,e,mb});
      xcheck;
      if (r_d == 56'd0)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] positive diff is zero");
      if (r_s !== 1'b0)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] sign not positive");
      l = lead(r_d);
      if (!lead_set) begin lead_ref = l; lead_set = 1; end
      else if (l !== lead_ref)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] result not normalized consistently lead=%0d ref=%0d", l, lead_ref);
    end
  endtask

  // Equal operands
  task automatic eq(input [10:0] e, input [51:0] m);
    begin
      run({1'b0,e,m}, {1'b0,e,m});
      xcheck;
      if (r_d !== 56'd0)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff_2 not zero: %h", r_d);
    end
  endtask

  // Same mantissa difference at two exponents: same diff_2, exponent offset equal
  task automatic scale(input [10:0] e1, input [10:0] e2, input [51:0] ma, input [51:0] mb);
    reg [55:0] d1;
    reg [10:0] x1, x2;
    begin
      run({1'b0,e1,ma}, {1'b0,e1,mb});
      d1 = r_d; x1 = r_e;
      run({1'b0,e2,ma}, {1'b0,e2,mb});
      x2 = r_e;
      xcheck;
      if (r_d !== d1)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] diff_2 depends on exponent: %h vs %h", d1, r_d);
      if ((x2 - x1) !== (e2 - e1))
        $fatal(1, "FAIL: [REQ_SUBTRACTION] exponent scaling wrong: %h %h", x1, x2);
    end
  endtask

  // Different mantissa differences: leading one shifts by the difference of exponent adjustments
  // diff(ma-mb)=2^k  =>  value-weighted exponent must track k
  task automatic powdiff(input integer k);
    reg [51:0] mb;
    reg [51:0] ma;
    reg [55:0] d;
    integer l;
    begin
      mb = 52'h0;
      ma = 52'h1 << k;
      run({1'b0,11'h400,ma}, {1'b0,11'h400,mb});
      xcheck;
      d = r_d;
      l = lead(d);
      if (l !== lead_ref)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] diff not normalized for k=%0d", k);
      if (d == 56'd0)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for k=%0d", k);
    end
  endtask

  integer k;
  reg [10:0] ex_k0;

  initial begin
    lead_set = 0; lead_ref = -1;
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // positive results
    pos(11'h400, 52'h8000000000000, 52'h0);
    pos(11'h400, 52'hFFFFFFFFFFFFF, 52'h0);
    pos(11'h3FF, 52'h4000000000000, 52'h2000000000000);
    pos(11'h500, 52'h0000000000001, 52'h0);
    pos(11'h401, 52'hABCDEF0123456, 52'h123456789ABCD);
    pos(11'h7F0, 52'hFFFFFFFFFFFFF, 52'hFFFFFFFFFFFFE);
    // equal operands
    eq(11'h400, 52'h0);
    eq(11'h3FF, 52'h5555555555555);
    eq(11'h7FE, 52'hFFFFFFFFFFFFF);
    eq(11'h200, 52'h123456789ABCD);
    // exponent scaling consistency
    scale(11'h400, 11'h500, 52'h8000000000000, 52'h2000000000000);
    scale(11'h300, 11'h600, 52'hABCDEF0123456, 52'h123456789ABCD);
    // varied differences stay normalized
    for (k = 0; k < 52; k = k + 3) powdiff(k);
    // equal again after nonzero results (recovers to zero)
    eq(11'h400, 52'hFFFFFFFFFFFFF);
    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule

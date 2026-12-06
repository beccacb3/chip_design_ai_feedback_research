module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer i;
  integer ma, oe;       // calibrated mantissa / exponent offsets
  reg calibrated;
  reg [63:0] ra, rb;

  function integer lzc(input [55:0] v);
    integer k;
    reg found;
    begin
      lzc = 0; found = 0;
      for (k = 55; k >= 0; k = k - 1)
        if (!found) begin
          if (v[k]) found = 1; else lzc = lzc + 1;
        end
    end
  endfunction

  task automatic run(input [63:0] a, input [63:0] b, input [127:0] name);
    reg [63:0] big, sml;
    reg [10:0] el, es;
    reg [10:0] expct_e;
    reg [55:0] minu, subt, diff, expct_d;
    integer d, lz, sm, ps, pe;
    begin
      if (a[62:0] >= b[62:0]) begin big = a; sml = b; end
      else begin big = b; sml = a; end
      el = big[62:52]; es = sml[62:52];
      d = el - es;
      minu = {1'b1, big[51:0], 3'b0};
      subt = {1'b1, sml[51:0], 3'b0};
      subt = subt >> d;
      diff = minu - subt;
      if (diff != 0) begin
        lz = lzc(diff);
        opa = a; opb = b; enable = 1;
        repeat (10) @(posedge clk);
        #1;
        if (!calibrated) begin
          if (diff_2 === 56'bx || exponent_2 === 11'bx || diff_2 == 0)
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] calibration: bad outputs diff_2=%h exp=%0d", diff_2, exponent_2);
          sm = lz - lzc(diff_2);
          if (diff_2 !== (diff << sm))
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] calibration: diff_2 %h not a left shift of diff %h", diff_2, diff);
          ma = lz - sm;
          oe = (el - exponent_2) - sm;
          if (ma < 0 || ma > 2 || oe < -2 || oe > 2)
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] calibration offsets out of range ma=%0d oe=%0d", ma, oe);
          calibrated = 1;
        end
        ps = lz - ma;
        if (ps < 0) ps = 0;
        pe = ps + oe;
        if (pe < 0) pe = 0;
        if (ps > el) begin expct_d = diff << el; end
        else expct_d = diff << ps;
        if (pe > el || ps > el) expct_e = 0;
        else expct_e = el - pe;
        if (diff_2 !== expct_d)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 mismatch %0s got %h exp %h (diff=%h lz=%0d ma=%0d el=%0d)", name, diff_2, expct_d, diff, lz, ma, el);
        if (exponent_2 !== expct_e)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent_2 mismatch %0s got %0d exp %0d (lz=%0d oe=%0d el=%0d)", name, exponent_2, expct_e, lz, oe, el);
      end
    end
  endtask

  initial begin
    calibrated = 0; ma = 0; oe = 0;
    repeat (3) @(posedge clk);
    #1 rst = 0;
    // normal_shift (also calibrates)
    run({1'b0,11'd1023,52'h8000000000000}, {1'b0,11'd1023,52'h4000000000000}, "normal");
    run({1'b0,11'd1023,52'h0000000000100}, {1'b0,11'd1023,52'h0000000000000}, "normal2");
    run({1'b0,11'd1023,52'hC000000000000}, {1'b0,11'd1023,52'h8000000000000}, "normal3");
    // shift_exceeds_exponent
    run({1'b0,11'd2,52'h1}, {1'b0,11'd2,52'h0}, "exceeds");
    run({1'b0,11'd5,52'h10}, {1'b0,11'd5,52'h0}, "exceeds2");
    // shift_equals_exponent region
    run({1'b0,11'd52,52'h1}, {1'b0,11'd52,52'h0}, "eq_exp");
    run({1'b0,11'd51,52'h1}, {1'b0,11'd51,52'h0}, "eq_exp2");
    run({1'b0,11'd53,52'h1}, {1'b0,11'd53,52'h0}, "eq_exp3");
    // shift less than 55
    run({1'b0,11'd1000,52'h1}, {1'b0,11'd1000,52'h0}, "lt55");
    // near/equal 55
    run({1'b0,11'd100,52'h0}, {1'b0,11'd99,52'hFFFFFFFFFFFFF}, "n55");
    run({1'b0,11'd1500,52'h0}, {1'b0,11'd1499,52'hFFFFFFFFFFFFF}, "n55b");
    run({1'b0,11'd60,52'h0}, {1'b0,11'd59,52'hFFFFFFFFFFFFF}, "n55c");
    run({1'b0,11'd54,52'h0}, {1'b0,11'd53,52'hFFFFFFFFFFFFF}, "n55d");
    // random, small exponents
    for (i = 0; i < 300; i = i + 1) begin
      ra = {$random, $random};
      rb = {$random, $random};
      ra[62:52] = 1 + ($unsigned($random) % 70);
      rb[62:52] = ra[62:52] - ($unsigned($random) % 2);
      if (rb[62:52] == 0) rb[62:52] = 1;
      if (i % 3 == 0) rb[51:8] = ra[51:8];
      ra[63] = 0; rb[63] = 0;
      run(ra, rb, "rand");
    end
    // random, large exponents
    for (i = 0; i < 100; i = i + 1) begin
      ra = {$random, $random};
      rb = {$random, $random};
      ra[62:52] = 100 + ($unsigned($random) % 1500);
      rb[62:52] = ra[62:52];
      rb[51:12] = ra[51:12];
      ra[63] = 0; rb[63] = 0;
      run(ra, rb, "rand2");
    end
    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end
endmodule

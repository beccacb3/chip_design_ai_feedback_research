module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer g;       // calibrated alignment of the DUT diff layout vs the TB model
  integer nruns;
  integer clampn, exactn, ltn;

  // Apply operands and let the pipeline settle
  task apply(input integer ea, input [51:0] ma, input integer eb, input [51:0] mb);
    reg [10:0] xa, xb;
    begin
      xa = ea; xb = eb;
      @(negedge clk);
      opa = {1'b0, xa, ma};
      opb = {1'b0, xb, mb};
      enable = 1;
      repeat (8) @(posedge clk);
      #1;
    end
  endtask

  // Model difference (requires ea >= eb, both normal)
  function [55:0] model_d(input integer ea, input [51:0] ma, input integer eb, input [51:0] mb);
    reg [55:0] L, S;
    begin
      L = {1'b1, ma, 3'b0};
      S = {1'b1, mb, 3'b0} >> (ea - eb);
      model_d = L - S;
    end
  endfunction

  function integer msbpos(input [55:0] v);
    integer i;
    begin
      msbpos = -1;
      for (i = 55; i >= 0; i = i - 1)
        if (msbpos < 0 && v[i]) msbpos = i;
    end
  endfunction

  // Calibrate g using a large exponent (no clamping): spec says exponent_2 = ea - shift
  task calibrate;
    reg [55:0] d;
    integer m, q, s;
    begin
      apply(1023, 52'h8000000000000, 1023, 52'h0);
      if (^exponent_2 === 1'bx || ^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] X on outputs in calibration");
      d = model_d(1023, 52'h8000000000000, 1023, 52'h0);
      m = msbpos(d);
      q = msbpos(diff_2);
      if (q < 0)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] zero diff_2 in calibration");
      if (exponent_2 > 1023)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent_2 %0d exceeds larger exponent", exponent_2);
      s = 1023 - exponent_2;
      g = q - m - s;
      if (g < -4 || g > 4)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] implausible calibration g=%0d", g);
    end
  endtask

  task run(input integer ea, input [51:0] ma, input integer eb, input [51:0] mb);
    reg [55:0] d;
    reg [63:0] dg, sh64;
    reg [55:0] expd;
    integer m, sexp, expe;
    begin
      apply(ea, ma, eb, mb);
      d = model_d(ea, ma, eb, mb);
      m = msbpos(d);
      if (m < 0) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] TB generated zero difference");
      dg = {8'b0, d};
      if (g >= 0) dg = dg << g; else dg = dg >> (-g);
      sexp = 55 - (m + g);   // shift needed to put MSB at bit 55
      if (sexp < 0) sexp = 0;
      if (sexp <= ea) begin
        expe = ea - sexp;
        sh64 = dg << sexp;
        if (sexp == ea) exactn = exactn + 1; else ltn = ltn + 1;
      end else begin
        expe = 0;            // shift exceeds exponent: shift by exponent only
        sh64 = dg << ea;
        clampn = clampn + 1;
      end
      expd = sh64[55:0];
      if (^exponent_2 === 1'bx || ^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] X on outputs (ea=%0d eb=%0d)", ea, eb);
      if (exponent_2 !== expe[10:0])
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent %0d expected %0d (ea=%0d eb=%0d sexp=%0d)", exponent_2, expe, ea, eb, sexp);
      if (diff_2[55:4] !== expd[55:4])
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff %h expected %h (ea=%0d eb=%0d sexp=%0d)", diff_2, expd, ea, eb, sexp);
      nruns = nruns + 1;
    end
  endtask

  integer k, o, e, j;
  integer elist [0:9];
  initial begin
    nruns = 0; clampn = 0; exactn = 0; ltn = 0;
    repeat (3) @(posedge clk);
    @(negedge clk) rst = 0;
    calibrate;

    // Normal shifts, large exponent
    for (k = 0; k < 52; k = k + 1)
      run(1023, (52'd1 << k), 1023, 52'h0);

    // Around the boundary shift == exponent (less, equal, exceeds)
    for (k = 0; k < 52; k = k + 1)
      for (o = -2; o <= 2; o = o + 1) begin
        e = (55 - (k + 3 + g)) + o;
        if (e >= 1 && e <= 2046)
          run(e, (52'd1 << k), e, 52'h0);
      end

    // Maximum shift (LSB only) and tiny exponents
    elist[0] = 1;  elist[1] = 2;  elist[2] = 10; elist[3] = 50; elist[4] = 51;
    elist[5] = 52; elist[6] = 53; elist[7] = 55; elist[8] = 56; elist[9] = 2046;
    for (j = 0; j < 10; j = j + 1) begin
      run(elist[j], 52'h1, elist[j], 52'h0);
      run(elist[j], 52'h2, elist[j], 52'h0);
      run(elist[j], 52'h8, elist[j], 52'h0);
      if (elist[j] >= 2) begin
        run(elist[j], 52'h0, elist[j] - 1, 52'h0);
        run(elist[j], 52'h0, elist[j] - 1, 52'hFFFFFFFFFFFF0);
      end
    end

    // Larger exponent difference, small shift
    run(1030, 52'h0, 1027, 52'h0);
    run(100, 52'h0, 99, 52'h8000000000000);
    run(30, 52'h0, 29, 52'h4000000000000);

    // Pseudo-random equal exponent, ma > mb
    for (k = 0; k < 20; k = k + 1)
      run(60 + k * 3, {32'h80000000, 20'h12345} + k, 60 + k * 3, 52'h80000000 >> (k % 8));

    if (nruns < 100)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] too few checks executed");
    if (clampn == 0 || ltn == 0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] scenario coverage missing (clamp=%0d less=%0d)", clampn, ltn);
    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end
endmodule

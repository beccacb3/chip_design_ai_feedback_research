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

  integer delta;   // calibrated: exponent_2 - ea when no normalization shift is needed
  integer P;       // calibrated: normalized MSB position of diff_2
  integer nruns;

  // Apply operands, wait for pipeline to settle
  task apply(input integer ea, input [51:0] ma, input integer eb, input [51:0] mb);
    reg [10:0] xa, xb;
    begin
      xa = ea;
      xb = eb;
      opa = {1'b0, xa, ma};
      opb = {1'b0, xb, mb};
      enable = 1;
      repeat (8) @(posedge clk);
      #1;
    end
  endtask

  // Calibration: no-shift case (1.0 - tiny)
  task calibrate;
    integer i;
    begin
      apply(1023, 52'h0, 1000, 52'h0);
      if (^exponent_2 === 1'bx || ^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] X on outputs in calibration");
      delta = exponent_2 - 1023;
      if (delta < -3 || delta > 3)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no-shift exponent %0d not near larger exponent 1023", exponent_2);
      P = -1;
      for (i = 55; i >= 0; i = i - 1)
        if (P < 0 && diff_2[i]) P = i;
      if (P < 0)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] zero mantissa in no-shift case");
    end
  endtask

  task run(input integer ea, input [51:0] ma, input integer eb, input [51:0] mb);
    reg [55:0] L, S, d, pat, expd, got, expd2;
    integer i, dd, msb, smodel, sdut, sh, expe;
    begin
      apply(ea, ma, eb, mb);
      dd = ea - eb;
      L = {1'b1, ma, 3'b0};
      S = {1'b1, mb, 3'b0} >> dd;
      d = L - S;
      msb = -1;
      for (i = 55; i >= 0; i = i - 1)
        if (msb < 0 && d[i]) msb = i;
      if (msb < 0) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] TB generated zero difference");
      smodel = 55 - msb;
      sdut = smodel - delta;           // shift amount the DUT applies
      pat = d << smodel;               // MSB at bit 55
      if (sdut <= ea) begin
        expe = ea - sdut;
        sh = 55 - P;
      end else begin
        expe = 0;                      // shift exceeds exponent: shift by ea only
        sh = 55 - P + (sdut - ea);
      end
      expd = pat >> sh;
      if (exponent_2 !== expe[10:0])
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent %0d expected %0d (ea=%0d eb=%0d sdut=%0d)", exponent_2, expe, ea, eb, sdut);
      got = diff_2 >> 4;
      expd2 = expd >> 4;
      if (got !== expd2)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff %h expected %h (ea=%0d eb=%0d sdut=%0d)", diff_2, expd, ea, eb, sdut);
      nruns = nruns + 1;
    end
  endtask

  integer k, o, e, j;
  integer elist [0:9];
  initial begin
    nruns = 0;
    repeat (3) @(posedge clk);
    #1 rst = 0;
    calibrate;

    // Normal shifts, large exponents, equal exponents
    for (k = 0; k < 52; k = k + 1)
      run(1023, (52'd1 << k), 1023, 52'h0);

    // Shift less than / equal / exceeding exponent, around each boundary
    for (k = 0; k < 52; k = k + 1)
      for (o = -2; o <= 2; o = o + 1) begin
        e = (52 - k) - delta + o;
        if (e >= 1 && e <= 2046)
          run(e, (52'd1 << k), e, 52'h0);
      end

    // Maximum shift (diff LSB only) with various exponents
    elist[0] = 1;  elist[1] = 2;   elist[2] = 10;  elist[3] = 50;  elist[4] = 51;
    elist[5] = 52; elist[6] = 53;  elist[7] = 55;  elist[8] = 56;  elist[9] = 2046;
    for (j = 0; j < 10; j = j + 1) begin
      run(elist[j], 52'h1, elist[j], 52'h0);
      run(elist[j], 52'h0, elist[j] - 1 + (elist[j] == 1 ? 1 : 0), 52'hFFFFFFFFFFFFF == 0 ? 52'h0 : 52'h0);
    end

    // Exponent difference of 1 with near-full cancellation
    for (j = 0; j < 10; j = j + 1)
      if (elist[j] >= 2)
        run(elist[j], 52'h0, elist[j] - 1, 52'hFFFFFFFFFFFF0);

    // Larger exponent difference, small shift
    run(1030, 52'h0, 1027, 52'h0);
    run(100, 52'h0, 99, 52'h8000000000000);
    run(30, 52'h0, 29, 52'h4000000000000);

    // Pseudo-random equal-exponent, ma > mb
    for (k = 0; k < 20; k = k + 1)
      run(60 + k * 3, {32'h80000000, 20'h12345} + k, 60 + k * 3, 52'h80000000 >> (k % 8));

    if (nruns < 100)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] too few checks executed");
    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end
endmodule

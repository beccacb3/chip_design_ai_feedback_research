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

  task run(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb);
    reg [55:0] L, S, d, nd;
    integer lz, i, dd, E;
    reg [10:0] expe;
    begin
      opa = {1'b0, ea, ma};
      opb = {1'b0, eb, mb};
      enable = 1;
      repeat (8) @(posedge clk);
      #1;
      dd = ea - eb;
      L = {1'b1, ma, 3'b0};
      S = {1'b1, mb, 3'b0} >> dd;
      d = L - S;
      lz = 0;
      for (i = 55; i >= 0; i = i - 1)
        if (d[i] && lz == 0 && i != 56) begin lz = 55 - i; i = -1; end
      E = ea;
      if (lz < E) begin nd = d << lz; expe = E - lz; end
      else begin nd = d << E; expe = 0; end
      if (exponent_2 !== expe)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent %0d expected %0d (ea=%0d lz=%0d)", exponent_2, expe, ea, lz);
      if (diff_2 !== nd)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff %h expected %h (ea=%0d lz=%0d)", diff_2, nd, ea, lz);
    end
  endtask

  integer k;
  initial begin
    repeat (3) @(posedge clk);
    #1 rst = 0;
    // no shift / small shifts, large exponent
    run(11'd1023, 52'h8000000000000, 11'd1023, 52'h0);          // lz 1
    run(11'd1023, 52'h0, 11'd1022, 52'hFFFFFFFFFFFFF);          // exponent diff 1
    run(11'd1030, 52'h0, 11'd1027, 52'h0);                      // d=3, lz1
    run(11'd1000, 52'h4000000000000, 11'd1000, 52'h0);          // lz 2
    // various shifts, equal exponents
    for (k = 0; k < 52; k = k + 1)
      run(11'd1023, (52'd1 << k), 11'd1023, 52'h0);             // shift 3+(51-k)
    // shift equals exponent / exceeds exponent
    run(11'd10, 52'h1, 11'd10, 52'h0);                          // lz 52 > 10
    run(11'd5,  52'h1, 11'd5,  52'h0);
    run(11'd1,  52'h1000, 11'd1, 52'h0);
    run(11'd2,  52'h8000000000000, 11'd2, 52'h0);               // lz 1 < 2
    run(11'd1,  52'h8000000000000, 11'd1, 52'h0);               // lz 1 == exp 1
    run(11'd2,  52'h4000000000000, 11'd2, 52'h0);               // lz 2 == exp 2
    run(11'd3,  52'h4000000000000, 11'd3, 52'h0);               // lz 2 < 3
    run(11'd52, 52'h1, 11'd52, 52'h0);                          // lz 52 == exp 52
    run(11'd53, 52'h1, 11'd53, 52'h0);                          // lz 52 < 53
    run(11'd51, 52'h1, 11'd51, 52'h0);                          // exceeds
    // near-max shift with d=1
    run(11'd100, 52'h0, 11'd99, 52'hFFFFFFFFFFFFF);
    run(11'd30,  52'h0, 11'd29, 52'hFFFFFFFFFFFFF);
    // random equal-exponent, ma > mb
    for (k = 0; k < 20; k = k + 1)
      run(11'd60 + k*3, {32'h80000000, 20'h12345} + k, 11'd60 + k*3, 52'h80000000 >> (k % 8));
    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end
endmodule

module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer k, i, cnt, pos, base, lastsum;
  reg [10:0] E;

  task run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (4) @(negedge clk);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    E = 11'h400;

    // diff_zero
    run({1'b0, E, 52'h0123456789ab}, {1'b0, E, 52'h0123456789ab});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero");

    // single-bit differences cover shifts from small to large
    for (k = 51; k >= 0; k = k - 1) begin
      run({1'b0, E, 52'h0} | (64'd1 << k), {1'b0, E, 52'h0});
      cnt = 0; pos = -1;
      for (i = 0; i < 56; i = i + 1)
        if (diff_2[i] === 1'b1) begin cnt = cnt + 1; pos = i; end
      if (cnt != 1 || ^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized single bit k=%0d diff=%h", k, diff_2);
      if (k == 51) begin
        base = pos;
        lastsum = exponent_2;
      end else begin
        if (pos != base)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] MSB position changed k=%0d pos=%0d", k, pos);
        // each lower k shifts one more: exponent drops by 1
        if (exponent_2 !== lastsum - 1)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent step k=%0d exp=%0d", k, exponent_2);
        lastsum = exponent_2;
      end
    end

    // msb set / second bit set: large difference needs little or no shift
    run({1'b0, E, 52'hFFFFFFFFFFFFF}, {1'b0, E, 52'h0});
    if (diff_2[55] !== 1'b1 && diff_2[54] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large diff msb not set");

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule

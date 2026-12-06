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

  integer k;
  integer e0;
  reg [10:0] E;
  reg [10:0] Esm;
  reg [51:0] mant;
  reg [63:0] a_v, b_v;

  // Apply operands, hold enable high long enough to flush the pipeline
  task run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
    end
  endtask

  task check_norm(input integer exp_expected, input [255:0] tag_id);
    begin
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X on outputs id=%0d", tag_id);
      if (diff_2 !== (56'd1 << 55))
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] not normalized id=%0d diff=%h", tag_id, diff_2);
      if ($signed({1'b0, exponent_2}) !== exp_expected)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent id=%0d got=%0d exp=%0d",
               tag_id, exponent_2, exp_expected);
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    E = 11'h400;
    Esm = 11'h400 - 11'd60;
    mant = 52'h0;

    // diff_zero: equal operands -> zero result
    run({1'b0, E, 52'h0123456789ab}, {1'b0, E, 52'h0123456789ab});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero diff=%h", diff_2);

    // diff_msb_set: shift 0 (b negligible after alignment) -> baseline exponent
    run({1'b0, E, 52'h0}, {1'b0, Esm, 52'h0});
    if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X on outputs msb case");
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] msb case msb not set diff=%h", diff_2);
    e0 = exponent_2;

    // diff_second_bit_set: shift 1 -> exponent e0-1
    run({1'b0, E, 52'h0}, {1'b0, E - 11'd1, 52'h0});
    check_norm(e0 - 1, 1000);

    // diff_shift_2 (and every shift 1..52): single-bit mantissa differences
    for (k = 51; k >= 0; k = k - 1) begin
      a_v = {1'b0, E, 52'h0} | (64'd1 << k);
      b_v = {1'b0, E, 52'h0};
      run(a_v, b_v);
      // shift = 52 - k ; k=50 gives shift 2; k=0 gives large shift 52
      check_norm(e0 - (52 - k), k);
    end

    // reversed operand order (b > a) gives same magnitude normalization
    for (k = 51; k >= 0; k = k - 7) begin
      a_v = {1'b0, E, 52'h0};
      b_v = {1'b0, E, 52'h0} | (64'd1 << k);
      run(a_v, b_v);
      check_norm(e0 - (52 - k), 2000 + k);
    end

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule

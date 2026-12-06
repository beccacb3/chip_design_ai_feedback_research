module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
  reg clk = 0;
  reg rst = 1;
  reg enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (4) @(negedge clk);
    end
  endtask

  task check_shift(input integer p);
    reg [10:0] e;
    integer sh;
    reg [51:0] m;
    begin
      e = 11'd1000;
      m = 52'd1 << p;
      apply({1'b0, e, m}, {1'b0, e, 52'd0});
      sh = 52 - p;
      if (diff_2[55] !== 1'b1)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2 MSB not set for bit %0d", p);
      if (exponent_2 !== (e - sh))
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent %0d expected %0d for bit %0d",
               exponent_2, e - sh, p);
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    for (i = 0; i <= 51; i = i + 1) check_shift(i);

    // MSB set already (shift 0 style): exponent differs by one
    apply({1'b0, 11'd1000, 52'd0}, {1'b0, 11'd999, 52'd0});
    if (diff_2[55] !== 1'b1)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff MSB case diff_2[55] not set");

    // zero difference
    apply({1'b0, 11'd1000, 52'h123456789AB}, {1'b0, 11'd1000, 52'h123456789AB});
    if (diff_2 !== 56'd0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff gave nonzero diff_2");

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    $finish;
  end
endmodule

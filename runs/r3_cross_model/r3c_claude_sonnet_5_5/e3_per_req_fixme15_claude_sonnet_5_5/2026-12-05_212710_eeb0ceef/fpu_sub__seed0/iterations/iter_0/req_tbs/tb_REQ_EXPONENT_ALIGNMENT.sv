module tb_REQ_EXPONENT_ALIGNMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Apply operands, wait for pipeline, then check exponent and MSB.
  task run(input [63:0] a, input [63:0] b, input [10:0] exp_e, input chk_msb, input [255:0] name);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (6) @(negedge clk);
      if (exponent_2 !== exp_e) begin
        $display("%0s exp got %h exp %h", name, exponent_2, exp_e);
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] exponent mismatch");
      end
      if (chk_msb && diff_2[55] !== 1'b1)
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] result not normalized");
    end
  endtask

  integer d;
  reg [10:0] ea;

  initial begin
    opa = 0; opb = 0;
    repeat (3) @(negedge clk);
    rst = 0;

    // equal exponents: 1.5 - 1.0 = 0.5
    run(64'h3FF8000000000000, 64'h3FF0000000000000, 11'h3FE, 1, "equal");
    // equal exponents, swapped order, same magnitude
    run(64'h3FF0000000000000, 64'h3FF8000000000000, 11'h3FE, 1, "equal_swap");

    // normal differences: 2^k - 2^(k-d) has exponent k-1 for d>=1
    for (d = 1; d <= 40; d = d + 3) begin
      ea = 11'd1023 + 11'd10;
      run({1'b0, ea, 52'h0}, {1'b0, ea - d[10:0], 52'h0}, ea - 11'd1, 1, "normal");
      // swapped operands give same exponent
      run({1'b0, ea - d[10:0], 52'h0}, {1'b0, ea, 52'h0}, ea - 11'd1, 1, "normal_swap");
    end

    // large normal (exp=1), small denormal: difference is 0.5*2^-1022
    @(negedge clk);
    opa = 64'h0010000000000000; opb = 64'h0008000000000000; enable = 1;
    repeat (6) @(negedge clk);
    if (diff_2 === 56'h0 || ^diff_2 === 1'bx)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] large_norm_small_denorm bad result");
    if (exponent_2 > 11'd1)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] large_norm_small_denorm exponent too large");

    // large normal exp=2, small denormal: diff exponent adjusted by 1
    @(negedge clk);
    opa = 64'h0020000000000000; opb = 64'h0008000000000000;
    repeat (6) @(negedge clk);
    if (diff_2 === 56'h0 || ^diff_2 === 1'bx)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp2 bad result");
    if (exponent_2 !== 11'd1 && exponent_2 !== 11'd2)
      $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp2 exponent");

    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule

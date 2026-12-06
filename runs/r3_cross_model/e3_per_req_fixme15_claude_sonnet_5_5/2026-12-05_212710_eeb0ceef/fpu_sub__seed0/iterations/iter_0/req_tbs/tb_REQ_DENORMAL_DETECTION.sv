module tb_REQ_DENORMAL_DETECTION;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task run(input [63:0] a, input [63:0] b, input [10:0] e, input [55:0] d,
           input chk_d, input [255:0] name);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (3) @(posedge clk);
      #1;
      if (exponent_2 !== e)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s exponent got %h exp %h", name, exponent_2, e);
      if (chk_d && diff_2 !== d)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s diff got %h exp %h", name, diff_2, d);
      if (!chk_d && diff_2 === 56'd0)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s diff zero", name);
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);
    @(negedge clk); rst = 0;
    run(64'h3FF0000000000000, 64'h0, 11'h3FF, 56'h80000000000000, 1, "small_zero");
    run(64'h0010000000000000, 64'h0008000000000000, 11'h000, 56'h80000000000000, 1, "large_norm_small_denorm_mantissa");
    run(64'h4000000000000000, 64'h3FF0000000000000, 11'h3FF, 56'h80000000000000, 1, "small_nonzero_by_exponent");
    run(64'h0000000000000003, 64'h0000000000000001, 11'h000, 56'h0, 0, "large_denormal");
    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule

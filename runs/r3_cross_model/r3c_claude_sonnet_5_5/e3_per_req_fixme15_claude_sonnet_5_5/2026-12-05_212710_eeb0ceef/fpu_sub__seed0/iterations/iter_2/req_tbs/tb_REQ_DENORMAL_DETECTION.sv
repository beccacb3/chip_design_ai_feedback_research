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

  task run(input [63:0] a, input [63:0] b, input [255:0] name);
    reg [10:0] ea, eb, es, el;
    reg [51:0] ma, mb, ms;
    reg exp_sd, exp_ld, exp_lnsd, exp_snz;
    begin
      ea = a[62:52]; eb = b[62:52];
      ma = a[51:0];  mb = b[51:0];
      if (ea >= eb) begin el = ea; es = eb; ms = mb; end
      else          begin el = eb; es = ea; ms = ma; end
      exp_sd   = (es == 11'd0);
      exp_ld   = (el == 11'd0);
      exp_lnsd = !exp_ld && exp_sd;
      exp_snz  = (es > 11'd0) || (ms != 52'd0);

      // Reset, then apply operands with enable
      @(negedge clk);
      rst = 1; enable = 0; opa = 64'd0; opb = 64'd0;
      repeat (2) @(negedge clk);
      rst = 0; opa = a; opb = b; enable = 1;
      repeat (6) @(posedge clk);
      #1;
      if (dut.small_is_denorm !== exp_sd)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_denorm got %b exp %b", name, dut.small_is_denorm, exp_sd);
      if (dut.large_is_denorm !== exp_ld)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s large_is_denorm got %b exp %b", name, dut.large_is_denorm, exp_ld);
      if (dut.large_norm_small_denorm !== exp_lnsd)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s large_norm_small_denorm got %b exp %b", name, dut.large_norm_small_denorm, exp_lnsd);
      if (dut.small_is_nonzero !== exp_snz)
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_nonzero got %b exp %b", name, dut.small_is_nonzero, exp_snz);
      if ((^exponent_2 === 1'bx) || (^diff_2 === 1'bx) || (sign === 1'bx))
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s outputs contain X", name);
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);

    // small_operand_zero: large normal, small exactly zero
    run(64'h3FF0000000000000, 64'h0000000000000000, "small_zero_b");
    run(64'h0000000000000000, 64'h3FF0000000000000, "small_zero_a");
    // small_operand_denormal + large_norm_small_denorm, nonzero by mantissa
    run(64'h4000000000000000, 64'h0000000000000001, "lnsd_mant_b");
    run(64'h0008000000000000, 64'h3FF0000000000000, "lnsd_mant_a");
    run(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, "lnsd_boundary");
    // small nonzero by exponent
    run(64'h4000000000000000, 64'h3FF0000000000000, "nonzero_exp");
    run(64'h3FF0000000000000, 64'h4000000000000000, "nonzero_exp_swapped");
    run(64'h7FE0000000000000, 64'h0010000000000000, "nonzero_exp_min_norm");
    // large operand denormal (both denormal)
    run(64'h0000000000000003, 64'h0000000000000001, "large_denorm");
    run(64'h0000000000000001, 64'h000FFFFFFFFFFFFF, "large_denorm_max");
    run(64'h000FFFFFFFFFFFFF, 64'h0000000000000000, "large_denorm_small_zero");

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end
endmodule

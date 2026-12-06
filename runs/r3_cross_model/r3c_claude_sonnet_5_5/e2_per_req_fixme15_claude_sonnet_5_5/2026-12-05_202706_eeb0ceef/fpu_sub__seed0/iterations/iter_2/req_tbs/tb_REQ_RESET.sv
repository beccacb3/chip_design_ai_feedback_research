module tb_REQ_RESET;
  reg clk = 0;
  reg rst = 0;
  reg enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer k;
  integer activity_seen;
  reg [63:0] pa [0:3];
  reg [63:0] pb [0:3];

  task automatic chk_zero(input [255:0] tag);
    begin
      if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0)
        $fatal(1, "FAIL: [REQ_RESET] outputs not zero (%0s): sign=%b diff_2=%h exp=%h",
               tag, sign, diff_2, exponent_2);
    end
  endtask

  // Run operations with reset low, sweeping fpu_op; no fatal on activity
  task automatic run_ops(input integer n, input [63:0] a, input [63:0] b);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) begin
        @(negedge clk);
        rst = 0; enable = 1;
        opa = a + i; opb = b + (i * 64'h100);
        fpu_op = i[2:0];
        @(posedge clk); #1;
        if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0)
          activity_seen = activity_seen + 1;
      end
    end
  endtask

  task automatic do_reset(input en, input integer cycles, input [63:0] a, input [63:0] b);
    integer i;
    begin
      @(negedge clk);
      rst = 1; enable = en; opa = a; opb = b; fpu_op = 3'd1;
      for (i = 0; i < cycles; i = i + 1) begin
        @(posedge clk); #1;
        chk_zero("during reset");
        @(negedge clk);
        opa = opa ^ 64'h0123456789ABCDEF;
        opb = opb + 64'h1111;
        fpu_op = fpu_op + 3'd1;
      end
    end
  endtask

  initial begin
    activity_seen = 0;
    pa[0] = 64'h4010000000000000; pb[0] = 64'h3FF0000000000000;
    pa[1] = 64'hC024000000000000; pb[1] = 64'h4000000000000000;
    pa[2] = 64'h0000000000000005; pb[2] = 64'h0000000000000003;
    pa[3] = 64'h7FEFFFFFFFFFFFFF; pb[3] = 64'h3CA0000000000001;

    // initial reset
    rst = 1; enable = 0;
    repeat (3) @(posedge clk);
    #1; chk_zero("initial reset");

    for (k = 0; k < 4; k = k + 1) begin
      // reset asserted, enable low
      run_ops(12, pa[k], pb[k]);
      do_reset(1'b0, 2, pa[k], pb[k]);
      chk_zero("reset enable low");

      // reset asserted with enable high
      @(negedge clk); rst = 0;
      run_ops(12, pb[k], pa[k]);
      do_reset(1'b1, 3, pa[k], pb[k]);
      chk_zero("reset enable high");
      @(negedge clk);
      rst = 0; enable = 0;
      repeat (2) @(posedge clk);
    end

    // long reset with enable high, then release with enable low
    run_ops(12, pa[0], pb[0]);
    do_reset(1'b1, 6, pa[1], pb[1]);
    @(negedge clk); rst = 0; enable = 0;
    @(posedge clk); #1;
    chk_zero("after release, enable low");

    // run again, then reset must clear again
    run_ops(12, pa[0], pb[0]);
    do_reset(1'b1, 2, pa[0], pb[0]);
    chk_zero("final reset");

    if (activity_seen == 0)
      $display("note: no non-zero output observed before reset");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule

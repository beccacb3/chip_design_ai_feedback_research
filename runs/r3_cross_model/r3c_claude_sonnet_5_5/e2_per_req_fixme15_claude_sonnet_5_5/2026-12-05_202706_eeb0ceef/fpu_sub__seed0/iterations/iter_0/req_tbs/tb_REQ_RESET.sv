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

  task automatic chk_zero(input [255:0] tag);
    begin
      if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0)
        $fatal(1, "FAIL: [REQ_RESET] outputs not zero (%0s): sign=%b diff_2=%h exp=%h",
               tag, sign, diff_2, exponent_2);
    end
  endtask

  task automatic run_ops(input integer n, input [63:0] a, input [63:0] b);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) begin
        @(negedge clk);
        enable = 1; rst = 0; opa = a + i; opb = b + i; fpu_op = 3'd1;
      end
      @(posedge clk); #1;
    end
  endtask

  task automatic do_reset(input en, input integer cycles, input [63:0] a, input [63:0] b);
    integer i;
    begin
      @(negedge clk);
      rst = 1; enable = en; opa = a; opb = b;
      for (i = 0; i < cycles; i = i + 1) begin
        @(posedge clk); #1;
        chk_zero("during reset");
        @(negedge clk);
        opa = opa ^ 64'h0123456789ABCDEF;
        opb = opb + 64'h1111;
      end
    end
  endtask

  integer k;
  reg [63:0] pa [0:3];
  reg [63:0] pb [0:3];

  initial begin
    pa[0] = 64'h4010000000000000; pb[0] = 64'h3FF0000000000000;
    pa[1] = 64'hC024000000000000; pb[1] = 64'h4000000000000000;
    pa[2] = 64'h0000000000000005; pb[2] = 64'h0000000000000003;
    pa[3] = 64'h7FEFFFFFFFFFFFFF; pb[3] = 64'h3CA0000000000001;

    // initial reset
    rst = 1; enable = 0;
    repeat (3) @(posedge clk);
    #1; chk_zero("initial reset");

    for (k = 0; k < 4; k = k + 1) begin
      // reset with enable low
      run_ops(6, pa[k], pb[k]);
      if (diff_2 === 56'd0 && exponent_2 === 11'd0 && !sign)
        $display("note: outputs zero before reset, scenario %0d", k);
      do_reset(1'b0, 2, pa[k], pb[k]);
      chk_zero("reset enable low");

      // reset with enable high
      @(negedge clk); rst = 0;
      run_ops(6, pb[k], pa[k]);
      do_reset(1'b1, 3, pa[k], pb[k]);
      chk_zero("reset enable high");
      @(negedge clk);
      rst = 0; enable = 0;
      repeat (2) @(posedge clk);
    end

    // reset held long, then release with enable low
    run_ops(4, pa[0], pb[0]);
    do_reset(1'b1, 6, pa[1], pb[1]);
    @(negedge clk); rst = 0; enable = 0;
    @(posedge clk); #1;
    chk_zero("after release, enable low");

    // recovery: operation after reset works (a-b, 4.0-1.0 = 3.0)
    @(negedge clk);
    enable = 1; opa = 64'h4010000000000000; opb = 64'h3FF0000000000000;
    repeat (6) @(posedge clk);
    #1;
    if (diff_2 === 56'd0 && exponent_2 === 11'd0)
      $fatal(1, "FAIL: [REQ_RESET] no activity after reset release");

    // reset again must clear
    do_reset(1'b1, 2, 64'h4010000000000000, 64'h3FF0000000000000);
    chk_zero("final reset");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule

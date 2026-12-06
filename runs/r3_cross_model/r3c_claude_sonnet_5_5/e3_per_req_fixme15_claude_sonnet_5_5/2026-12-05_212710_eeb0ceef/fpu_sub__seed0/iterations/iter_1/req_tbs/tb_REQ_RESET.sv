module tb_REQ_RESET;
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

  task check_zero(input [255:0] tag);
    begin
      if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0)
        $fatal(1, "FAIL: [REQ_RESET] outputs not zero (%0s): sign=%b diff_2=%h exp=%h",
               tag, sign, diff_2, exponent_2);
    end
  endtask

  task drive(input r, input en, input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      rst = r; enable = en; opa = a; opb = b; fpu_op = 3'b001;
    end
  endtask

  integer i;
  reg [63:0] pa [0:3];
  reg [63:0] pb [0:3];

  initial begin
    pa[0] = 64'h4014000000000000; pb[0] = 64'h3FF0000000000000;
    pa[1] = 64'hC024000000000000; pb[1] = 64'h4008000000000000;
    pa[2] = 64'h0000000000000005; pb[2] = 64'h0000000000000003;
    pa[3] = 64'h7FEFFFFFFFFFFFFF; pb[3] = 64'h3CA0000000000001;
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;

    // initial reset
    repeat (3) drive(1, 0, 64'h0, 64'h0);
    @(posedge clk); #1; check_zero("initial reset");

    for (i = 0; i < 4; i = i + 1) begin
      // run normal operation
      repeat (4) drive(0, 1, pa[i], pb[i]);
      @(posedge clk); #1;
      if (^{sign, diff_2, exponent_2} === 1'bx)
        $fatal(1, "FAIL: [REQ_RESET] X outputs after operation %0d", i);

      // reset asserted, enable low
      repeat (3) drive(1, 0, pa[i], pb[i]);
      @(posedge clk); #1; check_zero("reset enable low");

      // recover
      repeat (4) drive(0, 1, pa[i], pb[i]);

      // reset asserted with enable high, operands changing
      repeat (4) begin
        drive(1, 1, pa[i], pb[(i+1)%4]);
        @(posedge clk); #1; check_zero("reset with enable");
      end
      repeat (2) begin
        drive(1, 1, pb[i], pa[i]);
        @(posedge clk); #1; check_zero("reset with enable swapped");
      end
    end

    // hold outputs across a long reset
    repeat (5) begin
      drive(1, 1, 64'hFFFFFFFFFFFFFFFF, 64'h8000000000000001);
      @(posedge clk); #1; check_zero("long reset");
    end

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule

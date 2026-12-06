module tb_REQ_OPERAND_DECOMPOSITION;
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

  reg [10:0] exp_ea, exp_eb;
  reg [51:0] exp_ma, exp_mb;

  task automatic check;
    reg [51:0] ma, mb;
    begin
      ma = dut.mantissa_a;
      mb = dut.mantissa_b;
      if (dut.exponent_a !== exp_ea)
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch got %h exp %h", dut.exponent_a, exp_ea);
      if (dut.exponent_b !== exp_eb)
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch got %h exp %h", dut.exponent_b, exp_eb);
      if (ma !== exp_ma)
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch got %h exp %h", ma, exp_ma);
      if (mb !== exp_mb)
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch got %h exp %h", mb, exp_mb);
    end
  endtask

  // enabled operation: apply operands, clock, check decomposition
  task automatic apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      enable = 1; rst = 0; opa = a; opb = b;
      @(posedge clk);
      #1;
      exp_ea = a[62:52]; exp_eb = b[62:52];
      exp_ma = a[51:0];  exp_mb = b[51:0];
      check;
    end
  endtask

  integer i;
  reg [63:0] ra, rb;

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);
    @(negedge clk); rst = 0;

    // nonzero operands
    apply(64'h4008_0000_0000_0000, 64'h3FF0_0000_0000_0000);
    apply(64'hC01C_1234_5678_9ABC, 64'h4000_FEDC_BA98_7654);
    apply(64'h7FEF_FFFF_FFFF_FFFF, 64'hFFEF_FFFF_FFFF_FFFF);
    // denormal operands
    apply(64'h0000_0000_0000_0001, 64'h000F_FFFF_FFFF_FFFF);
    apply(64'h8008_0000_0000_0000, 64'h3FF0_0000_0000_0001);
    // zero operands
    apply(64'h0, 64'h3FF0_0000_0000_0000);
    apply(64'h4000_0000_0000_0000, 64'h0);
    apply(64'h0, 64'h0);
    apply(64'h8000_0000_0000_0000, 64'h8000_0000_0000_0000);
    // inf/nan style fields
    apply(64'h7FF0_0000_0000_0000, 64'h7FF8_0000_0000_0001);

    // pipeline disabled: registers must hold
    apply(64'h4012_3456_789A_BCDE, 64'h3FE0_1111_2222_3333);
    @(negedge clk);
    enable = 0; opa = 64'h7FEA_AAAA_AAAA_AAAA; opb = 64'h0005_5555_5555_5555;
    repeat (3) begin
      @(posedge clk); #1;
      check;
    end

    // re-enable captures new values
    apply(64'h7FEA_AAAA_AAAA_AAAA, 64'h0005_5555_5555_5555);

    // random
    for (i = 0; i < 100; i = i + 1) begin
      ra = {$urandom, $urandom};
      rb = {$urandom, $urandom};
      if (i % 10 == 0) ra[62:52] = 0;
      if (i % 7 == 0) rb[51:0] = 0;
      apply(ra, rb);
      if (i % 5 == 0) begin
        @(negedge clk);
        enable = 0; opa = ~ra; opb = ~rb;
        @(posedge clk); #1;
        check;
      end
    end

    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    $finish;
  end
endmodule

module tb_REQ_OPERAND_DECOMPOSITION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg [10:0] exp_ea, exp_eb;
  reg [51:0] exp_ma, exp_mb;
  integer i;

  task check;
    input [255:0] name;
    begin
      if (dut.exponent_a !== exp_ea) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch %0s got %h exp %h", name, dut.exponent_a, exp_ea);
      if (dut.exponent_b !== exp_eb) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch %0s got %h exp %h", name, dut.exponent_b, exp_eb);
      if (dut.mantissa_a !== exp_ma) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch %0s got %h exp %h", name, dut.mantissa_a, exp_ma);
      if (dut.mantissa_b !== exp_mb) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch %0s got %h exp %h", name, dut.mantissa_b, exp_mb);
    end
  endtask

  // apply enabled operands, update expected, check
  task apply;
    input [63:0] a, b;
    input [255:0] name;
    begin
      @(negedge clk);
      enable = 1; opa = a; opb = b;
      @(negedge clk);
      exp_ea = a[62:52]; exp_eb = b[62:52];
      exp_ma = a[51:0]; exp_mb = b[51:0];
      check(name);
    end
  endtask

  // disabled: change operands, registers must hold
  task hold;
    input [63:0] a, b;
    begin
      @(negedge clk);
      enable = 0; opa = a; opb = b;
      repeat (2) @(negedge clk);
      check("disabled");
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    apply(64'h4008000000000000, 64'h3FF0000000000000, "nonzero");
    apply(64'hC00123456789ABCD, 64'hBFE0FEDCBA987654, "nonzero neg");
    hold(64'h7FEFFFFFFFFFFFFF, 64'h1234567890ABCDEF);
    apply(64'h000FFFFFFFFFFFFF, 64'h0000000000000001, "denormal");
    apply(64'h8000000000000123, 64'h0008000000000000, "denormal2");
    hold(64'h4000000000000000, 64'h4000000000000000);
    apply(64'h0, 64'h3FF0000000000000, "zero a");
    apply(64'h3FF0000000000000, 64'h0, "zero b");
    apply(64'h0, 64'h0, "both zero");
    apply(64'h8000000000000000, 64'h0, "neg zero");
    apply(64'h7FF0000000000000, 64'h7FF8000000000001, "inf nan");
    apply(64'hFFFFFFFFFFFFFFFF, 64'hFFFFFFFFFFFFFFFF, "all ones");
    hold(64'h0, 64'h0);
    for (i = 0; i < 100; i = i + 1) begin
      apply({$random, $random}, {$random, $random}, "random");
      if (i % 5 == 0) hold({$random, $random}, {$random, $random});
    end
    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    $finish;
  end
endmodule

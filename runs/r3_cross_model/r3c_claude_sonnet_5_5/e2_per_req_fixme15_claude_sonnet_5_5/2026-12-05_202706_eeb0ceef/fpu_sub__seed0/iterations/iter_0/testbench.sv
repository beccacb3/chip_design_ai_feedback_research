`timescale 1ns/1ps

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;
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
      if (dut.exponent_a !== exp_ea) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch %0s got %h exp %h", name, dut.exponent_a, exp_ea); end
      if (dut.exponent_b !== exp_eb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch %0s got %h exp %h", name, dut.exponent_b, exp_eb); end
      if (dut.mantissa_a !== exp_ma) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch %0s got %h exp %h", name, dut.mantissa_a, exp_ma); end
      if (dut.mantissa_b !== exp_mb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch %0s got %h exp %h", name, dut.mantissa_b, exp_mb); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
    reg __req_done = 1'b0;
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

  function exp_sign(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agteb;
    begin
      agteb = (a[62:0] >= b[62:0]);
      if (agteb) exp_sign = a[63];
      else exp_sign = (~b[63]) ^ (op == 3'b000);
    end
  endfunction

  task run(input [63:0] a, input [63:0] b, input [2:0] op);
    reg e;
    integer i;
    begin
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      for (i = 0; i < 4; i = i + 1) @(negedge clk);
      e = exp_sign(a, b, op);
      if (sign !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d sign=%b expected=%b",
               a, b, op, sign, e); end
    end
  endtask

  integer k;
  reg [63:0] ra, rb;
  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    // a > b, positive and negative opa
    run(64'h4000_0000_0000_0000, 64'h3FF0_0000_0000_0000, 3'd0);
    run(64'hC000_0000_0000_0000, 64'h3FF0_0000_0000_0000, 3'd0);
    run(64'hC000_0000_0000_0000, 64'hBFF0_0000_0000_0000, 3'd1);
    run(64'h4000_0000_0000_0000, 64'hBFF0_0000_0000_0000, 3'd2);
    // equal operands
    run(64'h4000_0000_0000_0000, 64'h4000_0000_0000_0000, 3'd0);
    run(64'hC000_0000_0000_0000, 64'hC000_0000_0000_0000, 3'd0);
    // a < b, subtraction, both b signs
    run(64'h3FF0_0000_0000_0000, 64'h4000_0000_0000_0000, 3'd0);
    run(64'h3FF0_0000_0000_0000, 64'hC000_0000_0000_0000, 3'd0);
    run(64'hBFF0_0000_0000_0000, 64'h4000_0000_0000_0000, 3'd0);
    // a < b, other ops, both b signs
    for (k = 1; k < 8; k = k + 1) begin
      run(64'h3FF0_0000_0000_0000, 64'h4000_0000_0000_0000, k[2:0]);
      run(64'h3FF0_0000_0000_0000, 64'hC000_0000_0000_0000, k[2:0]);
      run(64'hBFF0_0000_0000_0000, 64'hC008_0000_0000_0000, k[2:0]);
    end
    // same exponent, mantissa decides
    run(64'h3FF0_0000_0000_0001, 64'h3FF0_0000_0000_0002, 3'd0);
    run(64'h3FF0_0000_0000_0003, 64'h3FF0_0000_0000_0002, 3'd0);
    run(64'h3FF0_0000_0000_0001, 64'hBFF0_0000_0000_0002, 3'd3);
    // zero and denormal
    run(64'h0, 64'h0, 3'd0);
    run(64'h0, 64'h8000_0000_0000_0001, 3'd0);
    run(64'h8000_0000_0000_0001, 64'h0000_0000_0000_0002, 3'd5);
    // random
    for (k = 0; k < 300; k = k + 1) begin
      ra = {$urandom, $urandom};
      rb = {$urandom, $urandom};
      if (k % 3 == 0) rb[62:52] = ra[62:52];
      run(ra, rb, $urandom % 8);
    end
    $display("PASS: [REQ_SIGN_DETERMINATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();

    initial begin
        wait (u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_SIGN_DETERMINATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

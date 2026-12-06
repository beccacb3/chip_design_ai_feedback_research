`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
      if (sign !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not zero (%0s)", tag); end
      if (diff_2 !== 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero (%0s): %h", tag, diff_2); end
      if (exponent_2 !== 11'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero (%0s): %h", tag, exponent_2); end
    end
  endtask

  task run_ops(input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) begin
        @(negedge clk);
        opa = {$random, $random};
        opb = {$random, $random};
        opa[62:52] = 11'h400 + i;
        opb[62:52] = 11'h3fe + i;
        fpu_op = 3'd1;
      end
    end
  endtask

  task do_reset(input en, input [255:0] tag);
    integer k;
    begin
      @(negedge clk);
      rst = 1;
      enable = en;
      for (k = 0; k < 5; k = k + 1) begin
        @(negedge clk);
        opa = {$random, $random};
        opb = {$random, $random};
        if (k >= 3) check_zero(tag);
      end
    end
  endtask

  integer r;
  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (4) @(negedge clk);
    check_zero("initial reset");
    for (r = 0; r < 3; r = r + 1) begin
      rst = 0; enable = 1;
      run_ops(8);
      do_reset(0, "reset enable low");
      rst = 0; enable = 1;
      run_ops(8);
      do_reset(1, "reset enable high");
      // release reset with enable low; outputs should remain cleared of old data
      @(negedge clk);
      rst = 0; enable = 0;
    end
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;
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

  task automatic check(input [63:0] a, input [63:0] b, input [255:0] name);
    begin
      if (dut.exponent_a !== a[62:52]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch got %h exp %h", dut.exponent_a, a[62:52]); end
      if (dut.exponent_b !== b[62:52]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch got %h exp %h", dut.exponent_b, b[62:52]); end
      if (dut.mantissa_a !== a[51:0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch got %h exp %h", dut.mantissa_a, a[51:0]); end
      if (dut.mantissa_b !== b[51:0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch got %h exp %h", dut.mantissa_b, b[51:0]); end
    end
  endtask

  task automatic apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      @(negedge clk);
      @(negedge clk);
      check(a, b, "en");
    end
  endtask

  reg [63:0] va [0:11];
  reg [63:0] vb [0:11];
  integer i;
  reg [63:0] pa, pb;

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    va[0] = 64'h3FF0000000000000; vb[0] = 64'h4000000000000000;
    va[1] = 64'h400921FB54442D18; vb[1] = 64'h3FE0000000000001;
    va[2] = 64'h0000000000000001; vb[2] = 64'h000FFFFFFFFFFFFF;
    va[3] = 64'h000123456789ABCD; vb[3] = 64'h3FF0000000000000;
    va[4] = 64'h0000000000000000; vb[4] = 64'h3FF8000000000000;
    va[5] = 64'h4008000000000000; vb[5] = 64'h0000000000000000;
    va[6] = 64'h0000000000000000; vb[6] = 64'h0000000000000000;
    va[7] = 64'hFFFFFFFFFFFFFFFF; vb[7] = 64'h7FFFFFFFFFFFFFFF;
    va[8] = 64'h8000000000000000; vb[8] = 64'h800FFFFFFFFFFFFF;
    va[9] = 64'hC010000000000000; vb[9] = 64'h4010000000000000;
    va[10] = 64'h7FF0000000000000; vb[10] = 64'h0008000000000000;
    va[11] = 64'h5555555555555555; vb[11] = 64'hAAAAAAAAAAAAAAAA;
    for (i = 0; i < 12; i = i + 1) apply(va[i], vb[i]);
    for (i = 0; i < 30; i = i + 1)
      apply({$random, $random}, {$random, $random});

    // disabled: registers must hold
    pa = 64'h4014000000000003; pb = 64'h0000000000000007;
    apply(pa, pb);
    @(negedge clk);
    enable = 0; opa = 64'h7FE123456789ABCD; opb = 64'h1230000000000009;
    repeat (3) @(negedge clk);
    check(pa, pb, "dis");

    // re-enable captures new values
    apply(64'h7FE123456789ABCD, 64'h1230000000000009);

    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

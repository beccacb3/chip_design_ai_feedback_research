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

// ===== Requirement Group: REQ_OPERAND_COMPARISON =====
module tb_REQ_OPERAND_COMPARISON;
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

  task automatic check(input [10:0] ea, input [51:0] ma,
                       input [10:0] eb, input [51:0] mb,
                       input sa, input sb, input string name);
    reg exp_gt, exp_et, man_gte, a_gte;
    begin
      @(negedge clk);
      opa = {sa, ea, ma};
      opb = {sb, eb, mb};
      enable = 1;
      repeat (4) @(posedge clk);
      #1;
      exp_gt  = (ea > eb);
      exp_et  = (ea == eb);
      man_gte = (ma >= mb);
      a_gte   = (ea > eb) || ((ea == eb) && (ma >= mb));

      if (dut.expa_gt_expb !== exp_gt)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s: expa_gt_expb=%b expected=%b",
               name, dut.expa_gt_expb, exp_gt); end
      if (exp_et && (dut.expa_et_expb !== 1'b1))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s: expa_et_expb=%b expected 1 (equal exp)",
               name, dut.expa_et_expb); end
      if ((ea < eb) && (dut.expa_et_expb !== 1'b0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s: expa_et_expb=%b expected 0 (a exp less)",
               name, dut.expa_et_expb); end
      if (exp_et && (dut.mana_gtet_manb !== man_gte))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s: mana_gtet_manb=%b expected=%b",
               name, dut.mana_gtet_manb, man_gte); end
      if (dut.a_gtet_b !== a_gte)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s: a_gtet_b=%b expected=%b",
               name, dut.a_gtet_b, a_gte); end
    end
  endtask

  task automatic both(input [10:0] ea, input [51:0] ma,
                      input [10:0] eb, input [51:0] mb, input string name);
    begin
      check(ea, ma, eb, mb, 1'b0, 1'b0, name);
      check(ea, ma, eb, mb, 1'b1, 1'b1, name);
    end
  endtask

  integer i;
  reg [10:0] e;
  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);
    @(negedge clk); rst = 0;

    both(11'h401, 52'h0, 11'h400, 52'hFFFFF, "exp a greater");
    both(11'h7FE, 52'h1, 11'h001, 52'h5, "exp a much greater");
    both(11'h400, 52'h0, 11'h400, 52'h0, "exp equal man equal");
    both(11'h3FF, 52'hFFFFF, 11'h400, 52'h0, "exp a less");
    both(11'h001, 52'h5, 11'h7FE, 52'h1, "exp a much less");
    both(11'h400, 52'h10, 11'h400, 52'h0F, "eq exp man a greater");
    both(11'h400, 52'h0F, 11'h400, 52'h10, "eq exp man a less");
    both(11'h400, 52'hABCDEF, 11'h400, 52'hABCDEF, "eq exp man equal");
    both(11'h000, 52'h2, 11'h000, 52'h1, "denorm a greater");
    both(11'h000, 52'h1, 11'h000, 52'h2, "denorm a less");
    both(11'h000, 52'h1, 11'h000, 52'h1, "denorm equal");
    both(11'h400, 52'h8000000000000, 11'h400, 52'h7FFFFFFFFFFFF, "msb man greater");

    for (i = 0; i < 20; i = i + 1) begin
      e = 11'h100 + i;
      both(e, 52'h123 + i, e, 52'h123, "loop eq exp");
      both(e, 52'h123, e + 11'd1, 52'h0, "loop exp less");
      both(e + 11'd1, 52'h0, e, 52'hFFF, "loop exp greater");
    end

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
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

  function exp_sign(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agtb;
    begin
      agtb = (a[62:52] > b[62:52]) ||
             (a[62:52] == b[62:52] && a[51:0] >= b[51:0]);
      if (agtb) exp_sign = a[63];
      else exp_sign = (~b[63]) ^ (op == 3'b000);
    end
  endfunction

  // Hold vector for several cycles to flush pipeline, then sample at negedge
  task check(input [63:0] a, input [63:0] b, input [2:0] op);
    reg e;
    begin
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      repeat (4) @(posedge clk);
      @(negedge clk);
      e = exp_sign(a, b, op);
      if (sign !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d exp=%b got=%b",
               a, b, op, e, sign); end
    end
  endtask

  task all_ops(input [63:0] a, input [63:0] b);
    integer k;
    begin
      for (k = 0; k < 8; k = k + 1) check(a, b, k[2:0]);
    end
  endtask

  integer i;
  reg [63:0] ra, rb;
  reg [31:0] r1, r2, r3;
  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(posedge clk);
    @(negedge clk); rst = 0;

    all_ops(64'h4000000000000000, 64'h3FF0000000000000);
    all_ops(64'hC000000000000000, 64'h3FF0000000000000);
    all_ops(64'h4000000000000000, 64'hBFF0000000000000);
    all_ops(64'hC000000000000000, 64'hBFF0000000000000);
    all_ops(64'h3FF0000000000000, 64'h3FF0000000000000);
    all_ops(64'hBFF0000000000000, 64'h3FF0000000000000);
    all_ops(64'h3FF0000000000002, 64'h3FF0000000000001);
    all_ops(64'h3FF0000000000001, 64'h3FF0000000000002);
    all_ops(64'hBFF0000000000001, 64'hBFF0000000000002);
    all_ops(64'h3FF0000000000000, 64'h4000000000000000);
    all_ops(64'hBFF0000000000000, 64'h4000000000000000);
    all_ops(64'h3FF0000000000000, 64'hC000000000000000);
    all_ops(64'hBFF0000000000000, 64'hC000000000000000);
    all_ops(64'h0, 64'h0);
    all_ops(64'h0, 64'h0000000000000001);
    all_ops(64'h8000000000000000, 64'h0000000000000001);
    all_ops(64'h0000000000000001, 64'h8000000000000000);

    for (i = 0; i < 300; i = i + 1) begin
      r1 = $random; r2 = $random; r3 = $random;
      ra = {r1, r2};
      rb = {r2 ^ r3, r1 + r3};
      if (i % 3 == 0) rb[62:52] = ra[62:52];
      check(ra, rb, r3[2:0]);
    end

    $display("PASS: [REQ_SIGN_DETERMINATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_OPERAND_COMPARISON u_REQ_OPERAND_COMPARISON();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_SIGN_DETERMINATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

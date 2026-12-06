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

// ===== Requirement Group: REQ_OPERAND_SELECTION =====
module tb_REQ_OPERAND_SELECTION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  // Captured selection results for ordering 1 (A>B) and ordering 2 (A<B)
  reg [10:0] el1, es1, el2, es2;
  reg [63:0] ml1, ms1, ml2, ms2;
  reg s1, s2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Apply operands at negedge and hold for the pipeline to settle
  task run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (8) @(negedge clk);
    end
  endtask

  // hi has larger magnitude, lo smaller
  task check_pair(input [63:0] hi, input [63:0] lo);
    reg [10:0] ehi, elo;
    begin
      ehi = hi[62:52];
      elo = lo[62:52];
      run(hi, lo);                       // a_greater_than_b
      s1 = sign;
      el1 = dut.exponent_large; es1 = dut.exponent_small;
      ml1 = dut.mantissa_large; ms1 = dut.mantissa_small;
      run(lo, hi);                       // a_less_than_b
      s2 = sign;
      el2 = dut.exponent_large; es2 = dut.exponent_small;
      ml2 = dut.mantissa_large; ms2 = dut.mantissa_small;

      if (el1 !== ehi) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_large wrong for A>B"); end
      if (es1 !== elo) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_small wrong for A>B"); end
      if (el2 !== ehi) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_large wrong for A<B"); end
      if (es2 !== elo) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_small wrong for A<B"); end
      if (ml1 !== ml2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_large differs between A>B and A<B"); end
      if (ms1 !== ms2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_small differs between A>B and A<B"); end
      if (ehi == elo) begin
        if (!(ml1 > ms1)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_large not greater than mantissa_small"); end
      end
      if (s1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign for A>B should be 0"); end
      if (s2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign for A<B should be 1"); end
    end
  endtask

  task check_equal(input [63:0] v);
    begin
      run(v, v);                         // a_equal_b
      if (dut.exponent_large !== v[62:52]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal case exponent_large wrong"); end
      if (dut.exponent_small !== v[62:52]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal case exponent_small wrong"); end
      if (dut.mantissa_large !== dut.mantissa_small) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal case mantissas differ"); end
      if (diff_2 !== 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff not zero"); end
    end
  endtask

  initial begin
    opa = 0; opb = 0;
    repeat (2) @(negedge clk);
    rst = 0;
    // same exponent, mantissa differs
    check_pair(64'h4000_0000_0000_0010, 64'h4000_0000_0000_0003);
    check_pair(64'h4008_0000_0000_0000, 64'h4000_0000_0000_0000);
    // differing exponents
    check_pair(64'h4010_0000_0000_0000, 64'h4000_0000_0000_0000);
    check_pair(64'h4020_0000_0000_0001, 64'h3FF0_0000_0000_0000);
    check_pair(64'h3FF8_0000_0000_0000, 64'h3FF0_0000_0000_0000);
    // equal operands
    check_equal(64'h4000_0000_0000_0005);
    check_equal(64'h3FF0_0000_0000_0000);
    $display("PASS: [REQ_OPERAND_SELECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_MANTISSA_ALIGNMENT =====
module tb_REQ_MANTISSA_ALIGNMENT;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(clk,rst,enable,opa,opb,fpu_op,sign,diff_2,exponent_2);
  always #5 clk=~clk;

  reg [55:0] e_diff;
  reg [10:0] e_exp;

  // Reference model: implicit bit at bit 54, normalize toward bit 54
  task model(input [63:0] a, input [63:0] b);
    reg [10:0] ea, eb, el, es;
    reg [51:0] ma, mb, mal, mas;
    reg agt;
    reg [55:0] ml, ms, sh, d;
    reg [10:0] ed;
    integer lz, i, done;
    begin
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = (ea>eb) || (ea==eb && ma>=mb);
      el = agt?ea:eb; es = agt?eb:ea;
      mal = agt?ma:mb; mas = agt?mb:ma;
      ml = {1'b0,(el!=0),mal,2'b00};
      ms = {1'b0,(es!=0),mas,2'b00};
      if (el!=0 && es==0) ed = el-1; else ed = el-es;
      if (ed>=56) sh = 56'd0; else sh = (ms >> ed);
      if (sh==0 && (es!=0 || mas!=0)) sh = 56'd1;
      d = ml - sh;
      lz=0; done=0;
      for (i=54;i>=0;i=i-1) begin
        if (!done) begin
          if (d[i]==1'b0) lz=lz+1; else done=1;
        end
      end
      if (el==0) begin e_diff = d; e_exp = 0; end
      else if (lz >= el) begin e_diff = d << (el-1); e_exp = 0; end
      else begin e_diff = d << lz; e_exp = el-lz; end
    end
  endtask

  task run(input [63:0] a, input [63:0] b, input [127:0] name);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(12) @(negedge clk);
      model(a,b);
      if (diff_2 !== e_diff)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %0s diff_2 %h exp %h",name,diff_2,e_diff); end
      if (exponent_2 !== e_exp)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_MANTISSA_ALIGNMENT] %0s exponent_2 %h exp %h",name,exponent_2,e_exp); end
    end
  endtask

  initial begin
    opa=0; opb=0;
    repeat(4) @(negedge clk);
    rst=0;
    repeat(2) @(negedge clk);
    // both normalized
    run({1'b0,11'h400,52'h8000000000000},{1'b0,11'h3FF,52'h4000000000000},"both_norm");
    run({1'b0,11'h401,52'h0000000000001},{1'b0,11'h400,52'hFFFFFFFFFFFFF},"both_norm2");
    // large denormal (both denormal)
    run({1'b0,11'h000,52'h8000000000000},{1'b0,11'h000,52'h2000000000000},"large_denorm");
    // small denormal, large normal
    run({1'b0,11'h001,52'h8000000000000},{1'b0,11'h000,52'h4000000000000},"small_denorm");
    run({1'b0,11'h002,52'h0000000000000},{1'b0,11'h000,52'h0000000000005},"small_denorm2");
    // shift makes subtrahend zero (fraction enable -> 1)
    run({1'b0,11'h500,52'h0000000000000},{1'b0,11'h100,52'h0000000000123},"shift_zero");
    run({1'b0,11'h7FE,52'h0000000000000},{1'b0,11'h010,52'h8000000000000},"shift_zero2");
    // shift does not zero
    run({1'b0,11'h400,52'h0000000000000},{1'b0,11'h3FE,52'h8000000000000},"shift_nz");
    run({1'b0,11'h410,52'h1234567890ABC},{1'b0,11'h40E,52'hFEDCBA9876543},"shift_nz2");
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SUBTRACTION =====
module tb_REQ_SUBTRACTION;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  integer lead_ref;      // leading-one position seen for first nonzero result
  reg     lead_set;
  reg [55:0] r_d;
  reg [10:0] r_e;
  reg        r_s;

  function integer lead(input [55:0] v);
    integer i;
    begin
      lead = -1;
      for (i = 0; i < 56; i = i + 1)
        if (v[i]) lead = i;
    end
  endfunction

  task automatic run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (16) @(negedge clk);
      r_d = diff_2; r_e = exponent_2; r_s = sign;
    end
  endtask

  task automatic xcheck;
    begin
      if ((^r_d === 1'bx) || (^r_e === 1'bx) || (r_s === 1'bx))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] outputs contain X/Z"); end
    end
  endtask

  // Positive result: opa > opb, same exponent
  task automatic pos(input [10:0] e, input [51:0] ma, input [51:0] mb);
    integer l;
    begin
      run({1'b0,e,ma}, {1'b0,e,mb});
      xcheck;
      if (r_d == 56'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] positive diff is zero"); end
      if (r_s !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign not positive"); end
      l = lead(r_d);
      if (!lead_set) begin lead_ref = l; lead_set = 1; end
      else if (l !== lead_ref)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] result not normalized consistently lead=%0d ref=%0d", l, lead_ref); end
    end
  endtask

  // Equal operands
  task automatic eq(input [10:0] e, input [51:0] m);
    begin
      run({1'b0,e,m}, {1'b0,e,m});
      xcheck;
      if (r_d !== 56'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff_2 not zero: %h", r_d); end
    end
  endtask

  // Same mantissa difference at two exponents: same diff_2, exponent offset equal
  task automatic scale(input [10:0] e1, input [10:0] e2, input [51:0] ma, input [51:0] mb);
    reg [55:0] d1;
    reg [10:0] x1, x2;
    begin
      run({1'b0,e1,ma}, {1'b0,e1,mb});
      d1 = r_d; x1 = r_e;
      run({1'b0,e2,ma}, {1'b0,e2,mb});
      x2 = r_e;
      xcheck;
      if (r_d !== d1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] diff_2 depends on exponent: %h vs %h", d1, r_d); end
      if ((x2 - x1) !== (e2 - e1))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] exponent scaling wrong: %h %h", x1, x2); end
    end
  endtask

  // Different mantissa differences: leading one shifts by the difference of exponent adjustments
  // diff(ma-mb)=2^k  =>  value-weighted exponent must track k
  task automatic powdiff(input integer k);
    reg [51:0] mb;
    reg [51:0] ma;
    reg [55:0] d;
    integer l;
    begin
      mb = 52'h0;
      ma = 52'h1 << k;
      run({1'b0,11'h400,ma}, {1'b0,11'h400,mb});
      xcheck;
      d = r_d;
      l = lead(d);
      if (l !== lead_ref)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] diff not normalized for k=%0d", k); end
      if (d == 56'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for k=%0d", k); end
    end
  endtask

  integer k;
  reg [10:0] ex_k0;

  initial begin
    lead_set = 0; lead_ref = -1;
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // positive results
    pos(11'h400, 52'h8000000000000, 52'h0);
    pos(11'h400, 52'hFFFFFFFFFFFFF, 52'h0);
    pos(11'h3FF, 52'h4000000000000, 52'h2000000000000);
    pos(11'h500, 52'h0000000000001, 52'h0);
    pos(11'h401, 52'hABCDEF0123456, 52'h123456789ABCD);
    pos(11'h7F0, 52'hFFFFFFFFFFFFF, 52'hFFFFFFFFFFFFE);
    // equal operands
    eq(11'h400, 52'h0);
    eq(11'h3FF, 52'h5555555555555);
    eq(11'h7FE, 52'hFFFFFFFFFFFFF);
    eq(11'h200, 52'h123456789ABCD);
    // exponent scaling consistency
    scale(11'h400, 11'h500, 52'h8000000000000, 52'h2000000000000);
    scale(11'h300, 11'h600, 52'hABCDEF0123456, 52'h123456789ABCD);
    // varied differences stay normalized
    for (k = 0; k < 52; k = k + 3) powdiff(k);
    // equal again after nonzero results (recovers to zero)
    eq(11'h400, 52'hFFFFFFFFFFFFF);
    $display("PASS: [REQ_SUBTRACTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_OPERAND_COMPARISON u_REQ_OPERAND_COMPARISON();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_OPERAND_SELECTION u_REQ_OPERAND_SELECTION();
    tb_REQ_MANTISSA_ALIGNMENT u_REQ_MANTISSA_ALIGNMENT();
    tb_REQ_SUBTRACTION u_REQ_SUBTRACTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_OPERAND_SELECTION.__req_done && u_REQ_MANTISSA_ALIGNMENT.__req_done && u_REQ_SUBTRACTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

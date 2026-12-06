`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] outputs not zero (%0s): sign=%b diff_2=%h exp=%h",
               tag, sign, diff_2, exponent_2); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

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

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  task run(input [63:0] a, input [63:0] b, input [127:0] name);
    reg [10:0] ea, eb, es, el;
    reg [51:0] ma, mb, ms;
    reg agt, e_sd, e_ld, e_lnsd, e_nz;
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(6) @(negedge clk);
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agt = (ea>eb) || (ea==eb && ma>=mb);
      if (agt) begin el=ea; es=eb; ms=mb; end
      else begin el=eb; es=ea; ms=ma; end
      e_sd = (es==0);
      e_ld = (el==0);
      e_lnsd = !e_ld && e_sd;
      e_nz = (es>0) || (ms!=0);
      if (dut.exponent_small !== es)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s exponent_small got %h exp %h",name,dut.exponent_small,es); end
      if (dut.exponent_large !== el)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s exponent_large got %h exp %h",name,dut.exponent_large,el); end
      if (dut.small_is_denorm !== e_sd)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_denorm got %b exp %b",name,dut.small_is_denorm,e_sd); end
      if (dut.large_is_denorm !== e_ld)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s large_is_denorm got %b exp %b",name,dut.large_is_denorm,e_ld); end
      if (dut.large_norm_small_denorm !== e_lnsd)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s large_norm_small_denorm got %b exp %b",name,dut.large_norm_small_denorm,e_lnsd); end
      if (dut.small_is_nonzero !== e_nz)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_nonzero got %b exp %b",name,dut.small_is_nonzero,e_nz); end
    end
  endtask

  initial begin
    opa=0; opb=0;
    repeat(2) @(negedge clk);
    rst=0;
    // large normal, small denormal
    run({1'b0,11'h005,52'h0}, {1'b0,11'h000,52'h4000000000000}, "lnsd_a");
    run({1'b0,11'h001,52'h123}, {1'b0,11'h000,52'hFFFFFFFFFFFFF}, "lnsd_b");
    run({1'b0,11'h010,52'h0}, {1'b0,11'h000,52'h1}, "lnsd_c");
    run({1'b0,11'h000,52'h4000000000000}, {1'b0,11'h005,52'h0}, "lnsd_swap");
    // both denormal
    run({1'b0,11'h000,52'h8000000000000}, {1'b0,11'h000,52'h2000000000000}, "both_den");
    run({1'b0,11'h000,52'h1000}, {1'b0,11'h000,52'h10}, "both_den2");
    run({1'b0,11'h000,52'h10}, {1'b0,11'h000,52'h1000}, "both_den3");
    // both denormal and zero
    run(64'h0, 64'h0, "both_zero");
    // small nonzero by exponent
    run({1'b0,11'h400,52'h5}, {1'b0,11'h3F0,52'h0}, "nz_exp");
    run({1'b0,11'h002,52'h0}, {1'b0,11'h001,52'h0}, "nz_exp2");
    run({1'b0,11'h7FE,52'h0}, {1'b0,11'h7FD,52'h0}, "nz_exp3");
    // small nonzero by mantissa (exp 0)
    run({1'b0,11'h002,52'h0}, {1'b0,11'h000,52'h1}, "nz_man");
    run({1'b0,11'h001,52'h0}, {1'b0,11'h000,52'h8000000000000}, "nz_man2");
    // small zero
    run({1'b0,11'h3FF,52'h0}, {1'b0,11'h000,52'h0}, "zero_small");
    run({1'b0,11'h001,52'hABC}, {1'b0,11'h000,52'h0}, "zero_small2");
    run({1'b0,11'h7FE,52'hFFF}, {1'b0,11'h000,52'h0}, "zero_small3");
    run({1'b0,11'h000,52'h0}, {1'b0,11'h001,52'h7}, "zero_small_swap");
    $display("PASS: [REQ_DENORMAL_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SUBTRACTION =====
module tb_REQ_SUBTRACTION;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  reg [55:0] d_175_125, d_4_1, d_neg, d_pos;
  reg s_pos, s_neg;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
    end
  endtask

  task check_known;
    begin
      if ((^diff_2) === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on diff_2"); end
      if ((^exponent_2) === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on exponent_2"); end
      if ((^sign) === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] X on sign"); end
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 3'b001;
    repeat (3) @(negedge clk);
    rst = 0;

    // Unequal first so output is nonzero
    apply(64'h3FFC000000000000, 64'h3FF4000000000000); // 1.75 - 1.25
    check_known;
    if (diff_2 === 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for unequal operands"); end
    if (sign !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 0 for a>b"); end
    d_175_125 = diff_2;

    // Equal operands -> zero difference
    apply(64'h4008000000000000, 64'h4008000000000000);
    check_known;
    if (diff_2 !== 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff nonzero"); end

    // Unequal again, then equal 1.0
    apply(64'h4010000000000000, 64'h3FF0000000000000); // 4 - 1
    check_known;
    if (diff_2 === 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for 4-1"); end
    if (sign !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign for 4-1"); end
    d_4_1 = diff_2;
    if (d_4_1 === d_175_125) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] different operands gave same diff"); end

    apply(64'h3FF0000000000000, 64'h3FF0000000000000);
    check_known;
    if (diff_2 !== 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] equal 1.0 diff nonzero"); end

    // Symmetry: a-b vs b-a
    apply(64'h4014000000000000, 64'h4000000000000000); // 5 - 2
    check_known;
    d_pos = diff_2; s_pos = sign;
    if (d_pos === 56'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] zero diff for 5-2"); end
    if (s_pos !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign for 5-2"); end
    apply(64'h4000000000000000, 64'h4014000000000000); // 2 - 5
    check_known;
    d_neg = diff_2; s_neg = sign;
    if (s_neg !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for a<b"); end
    if (d_neg !== d_pos) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] magnitude mismatch for swapped operands"); end

    // Same exponent, swapped
    apply(64'h3FF4000000000000, 64'h3FFC000000000000);
    check_known;
    if (sign !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] sign should be 1 for 1.25-1.75"); end
    if (diff_2 !== d_175_125) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] swapped same-exp magnitude mismatch"); end

    $display("PASS: [REQ_SUBTRACTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_NORMALIZATION_SHIFT_DETECTION =====
module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (10) @(negedge clk);
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] X/Z on outputs diff=%h exp=%h", diff_2, exponent_2); end
    end
  endtask

  task check_norm(input [255:0] tag);
    begin
      if (diff_2[54] !== 1'b1 || diff_2[55] !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] not normalized (%0s) diff=%h", tag, diff_2); end
    end
  endtask

  integer j;
  integer nz_count;
  reg [10:0] prev_exp;
  reg [51:0] fb;
  reg [51:0] mask;
  reg [51:0] one52;

  initial begin
    one52 = 52'd1;
    repeat (3) @(negedge clk);
    rst = 0;
    apply({1'b0, 11'h400, 52'h1}, {1'b0, 11'h400, 52'h0});

    // diff_zero
    apply({1'b0, 11'h400, 52'h123456789ab}, {1'b0, 11'h400, 52'h123456789ab});
    if (diff_2 !== 56'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero: %h", diff_2); end

    // diff_msb_set: 2.0 - 1.0
    apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, 52'd0});
    check_norm("2.0-1.0");
    prev_exp = exponent_2;

    // progressive shifts: 2.0 - (2 - 2^-j) = 2^-j
    for (j = 1; j <= 50; j = j + 1) begin
      mask = (one52 << (52 - j)) - 52'd1;
      fb = ~mask;
      apply({1'b0, 11'h401, 52'd0}, {1'b0, 11'h400, fb});
      check_norm("progressive");
      if (prev_exp > 11'd1 && exponent_2 !== prev_exp - 11'd1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent step j=%0d got %h prev %h", j, exponent_2, prev_exp); end
      prev_exp = exponent_2;
    end

    // large exponent difference cases
    apply({1'b0, 11'h401, 52'hFFFFFFFFFFFFF}, {1'b0, 11'h400, 52'd0});
    check_norm("large");
    apply({1'b0, 11'h402, 52'h8000000000000}, {1'b0, 11'h400, 52'h4000000000000});
    check_norm("expdiff2");

    // equal exponents, single-bit differences
    nz_count = 0;
    prev_exp = 11'd0;
    for (j = 51; j >= 0; j = j - 1) begin
      apply({1'b0, 11'h400, one52 << j}, {1'b0, 11'h400, 52'd0});
      if (diff_2 !== 56'd0) begin
        check_norm("equal-exp");
        if (nz_count > 0 && prev_exp > 11'd1 && exponent_2 !== prev_exp - 11'd1)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] equal-exp exponent step bit=%0d got %h prev %h", j, exponent_2, prev_exp); end
        prev_exp = exponent_2;
        nz_count = nz_count + 1;
      end
    end

    // diff_zero again
    apply({1'b0, 11'h3FF, 52'h5}, {1'b0, 11'h3FF, 52'h5});
    if (diff_2 !== 56'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff not zero (2): %h", diff_2); end

    $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();
    tb_REQ_SUBTRACTION u_REQ_SUBTRACTION();
    tb_REQ_NORMALIZATION_SHIFT_DETECTION u_REQ_NORMALIZATION_SHIFT_DETECTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done && u_REQ_SUBTRACTION.__req_done && u_REQ_NORMALIZATION_SHIFT_DETECTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

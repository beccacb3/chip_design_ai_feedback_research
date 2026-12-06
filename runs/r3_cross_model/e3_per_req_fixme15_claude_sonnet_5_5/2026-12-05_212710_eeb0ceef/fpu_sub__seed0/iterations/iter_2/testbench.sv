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
      if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] outputs not zero (%0s): sign=%b diff_2=%h exp=%h",
               tag, sign, diff_2, exponent_2); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] X outputs after operation %0d", i); end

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

  reg [10:0] exp_ea, exp_eb;
  reg [51:0] exp_ma, exp_mb;

  task automatic check;
    reg [51:0] ma, mb;
    begin
      ma = dut.mantissa_a;
      mb = dut.mantissa_b;
      if (dut.exponent_a !== exp_ea)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch got %h exp %h", dut.exponent_a, exp_ea); end
      if (dut.exponent_b !== exp_eb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch got %h exp %h", dut.exponent_b, exp_eb); end
      if (ma !== exp_ma)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch got %h exp %h", ma, exp_ma); end
      if (mb !== exp_mb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch got %h exp %h", mb, exp_mb); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_COMPARISON =====
module tb_REQ_OPERAND_COMPARISON;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=1;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk=~clk;

  task run(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb,
           input exp_sign, input [255:0] name);
    integer i;
    begin
      @(negedge clk);
      opa = {1'b0, ea, ma};
      opb = {1'b0, eb, mb};
      fpu_op = 3'd1;
      enable = 1;
      for (i=0;i<6;i=i+1) @(negedge clk);
      if (^{sign,diff_2,exponent_2} === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs"); end
      if (sign !== exp_sign)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] sign mismatch %0s", name); end
      if (exponent_2 > ((ea > eb) ? ea : eb))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent too large %0s", name); end
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst = 0;
    run(11'h400, 52'h0,  11'h3FF, 52'hF, 1'b0, "exp_a_greater");
    run(11'h400, 52'h5,  11'h400, 52'h5, 1'b0, "all_equal");
    run(11'h3FE, 52'hF,  11'h400, 52'h1, 1'b1, "exp_a_less");
    run(11'h400, 52'h9,  11'h400, 52'h3, 1'b0, "mant_a_greater");
    run(11'h400, 52'h3,  11'h400, 52'h9, 1'b1, "mant_a_less");
    run(11'h7FE, 52'h0,  11'h001, 52'hFFFFF, 1'b0, "big_exp_a_greater");
    run(11'h001, 52'hFFFFF, 11'h7FE, 52'h0, 1'b1, "big_exp_a_less");
    $display("PASS: [REQ_OPERAND_COMPARISON]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task automatic run(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agteb;
    reg exp_sign;
    begin
      agteb = (a[62:52] > b[62:52]) ||
              ((a[62:52] == b[62:52]) && (a[51:0] >= b[51:0]));
      exp_sign = agteb ? a[63] : ((!b[63]) ^ (op == 3'b000));
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      repeat (4) @(negedge clk);
      if (sign !== exp_sign)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d sign=%b exp=%b",
               a, b, op, sign, exp_sign); end
    end
  endtask

  integer i;
  reg [63:0] ra, rb;
  initial begin
    opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    // a > b, positive and negative opa
    run(64'h4010000000000000, 64'h3FF0000000000000, 0);
    run(64'hC010000000000000, 64'h3FF0000000000000, 0);
    run(64'hC010000000000000, 64'hBFF0000000000000, 1);
    run(64'h4010000000000000, 64'hBFF0000000000000, 3);
    // equal magnitude -> a>=b
    run(64'h3FF0000000000000, 64'h3FF0000000000000, 0);
    run(64'hBFF0000000000000, 64'h3FF0000000000000, 0);
    // mantissa-only comparison
    run(64'h3FF8000000000000, 64'h3FF4000000000000, 0);
    run(64'h3FF4000000000000, 64'h3FF8000000000000, 0);
    run(64'h3FF4000000000000, 64'hBFF8000000000000, 0);
    run(64'h3FF4000000000000, 64'h3FF8000000000000, 1);
    run(64'h3FF4000000000000, 64'hBFF8000000000000, 1);
    // a < b, subtraction, b sign positive/negative
    run(64'h3FF0000000000000, 64'h4010000000000000, 0);
    run(64'h3FF0000000000000, 64'hC010000000000000, 0);
    // a < b, other ops
    for (i = 1; i < 8; i = i + 1) begin
      run(64'h3FF0000000000000, 64'h4010000000000000, i[2:0]);
      run(64'hBFF0000000000000, 64'hC010000000000000, i[2:0]);
      run(64'h3FF0000000000000, 64'hC010000000000000, i[2:0]);
    end
    // random
    for (i = 0; i < 200; i = i + 1) begin
      ra = {$random, $random};
      rb = {$random, $random};
      if (i % 3 == 0) rb[62:52] = ra[62:52];
      run(ra, rb, $random);
    end
    $display("PASS: [REQ_SIGN_DETERMINATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTION =====
module tb_REQ_OPERAND_SELECTION;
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

  localparam LAT = 16; // generous pipeline flush time

  reg s1, s2;
  reg [55:0] d1, d2;
  reg [10:0] e1, e2;

  // Hold operands long enough for the pipeline to flush, then sample at negedge
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (LAT) @(negedge clk);
    end
  endtask

  // Unequal operands: larger-minus-smaller magnitude must not depend on operand order
  task chk_ne(input [63:0] a, input [63:0] b);
    begin
      apply(a, b);
      s1 = sign; d1 = diff_2; e1 = exponent_2;
      apply(b, a);
      s2 = sign; d2 = diff_2; e2 = exponent_2;
      if ((^d1 === 1'bx) || (^e1 === 1'bx) || (s1 === 1'bx))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on outputs for a-b %h %h", a, b); end
      if ((^d2 === 1'bx) || (^e2 === 1'bx) || (s2 === 1'bx))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on outputs for b-a %h %h", a, b); end
      if (d1 !== d2)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff differs on swap %h %h (%h vs %h)", a, b, d1, d2); end
      if (e1 !== e2)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent differs on swap %h %h (%h vs %h)", a, b, e1, e2); end
      if (d1 === 56'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff zero for unequal operands %h %h", a, b); end
      if (a[63] == b[63]) begin
        if (s1 === s2)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] sign did not flip on swap %h %h", a, b); end
      end
    end
  endtask

  task chk_eq(input [63:0] a);
    begin
      apply(a, a);
      if (^diff_2 === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] X on diff for equal operands %h", a); end
      if (diff_2 !== 56'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] equal operands diff nonzero %h", a); end
    end
  endtask

  integer i;
  reg [63:0] la [0:7];
  reg [63:0] lb [0:7];

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 3'b001;
    repeat (3) @(negedge clk);
    rst = 0;
    // a>b / a<b pairs (each run in both orders)
    la[0] = 64'h4010000000000000; lb[0] = 64'h3FF0000000000000;
    la[1] = 64'h3FF8000000000000; lb[1] = 64'h3FF4000000000000;
    la[2] = 64'h3FF0000000000000; lb[2] = 64'h4010000000000000;
    la[3] = 64'h3FF2000000000000; lb[3] = 64'h3FFA000000000000;
    la[4] = 64'hC010000000000000; lb[4] = 64'hBFF0000000000000;
    la[5] = 64'hBFF8000000000000; lb[5] = 64'hBFF4000000000000;
    la[6] = 64'hBFF0000000000000; lb[6] = 64'hC010000000000000;
    la[7] = 64'h4340000000000000; lb[7] = 64'h3CB0000000000000;
    for (i = 0; i < 8; i = i + 1)
      chk_ne(la[i], lb[i]);
    // equal operands
    chk_eq(64'h3FF0000000000000);
    chk_eq(64'hBFF8000000000000);
    chk_eq(64'h4123456789ABCDEF);
    $display("PASS: [REQ_OPERAND_SELECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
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

  task run(input [63:0] a, input [63:0] b, input [255:0] name);
    reg [10:0] ea, eb, es, el;
    reg [51:0] ma, mb, ms;
    reg exp_sd, exp_ld, exp_lnsd, exp_snz;
    begin
      ea = a[62:52]; eb = b[62:52];
      ma = a[51:0];  mb = b[51:0];
      if (ea >= eb) begin el = ea; es = eb; ms = mb; end
      else          begin el = eb; es = ea; ms = ma; end
      exp_sd   = (es == 11'd0);
      exp_ld   = (el == 11'd0);
      exp_lnsd = !exp_ld && exp_sd;
      exp_snz  = (es > 11'd0) || (ms != 52'd0);

      // Reset, then apply operands with enable
      @(negedge clk);
      rst = 1; enable = 0; opa = 64'd0; opb = 64'd0;
      repeat (2) @(negedge clk);
      rst = 0; opa = a; opb = b; enable = 1;
      repeat (6) @(posedge clk);
      #1;
      if (dut.small_is_denorm !== exp_sd)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_denorm got %b exp %b", name, dut.small_is_denorm, exp_sd); end
      if (dut.large_is_denorm !== exp_ld)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s large_is_denorm got %b exp %b", name, dut.large_is_denorm, exp_ld); end
      if (dut.large_norm_small_denorm !== exp_lnsd)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s large_norm_small_denorm got %b exp %b", name, dut.large_norm_small_denorm, exp_lnsd); end
      if (dut.small_is_nonzero !== exp_snz)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s small_is_nonzero got %b exp %b", name, dut.small_is_nonzero, exp_snz); end
      if ((^exponent_2 === 1'bx) || (^diff_2 === 1'bx) || (sign === 1'bx))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %0s outputs contain X", name); end
    end
  endtask

  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (2) @(posedge clk);

    // small_operand_zero: large normal, small exactly zero
    run(64'h3FF0000000000000, 64'h0000000000000000, "small_zero_b");
    run(64'h0000000000000000, 64'h3FF0000000000000, "small_zero_a");
    // small_operand_denormal + large_norm_small_denorm, nonzero by mantissa
    run(64'h4000000000000000, 64'h0000000000000001, "lnsd_mant_b");
    run(64'h0008000000000000, 64'h3FF0000000000000, "lnsd_mant_a");
    run(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, "lnsd_boundary");
    // small nonzero by exponent
    run(64'h4000000000000000, 64'h3FF0000000000000, "nonzero_exp");
    run(64'h3FF0000000000000, 64'h4000000000000000, "nonzero_exp_swapped");
    run(64'h7FE0000000000000, 64'h0010000000000000, "nonzero_exp_min_norm");
    // large operand denormal (both denormal)
    run(64'h0000000000000003, 64'h0000000000000001, "large_denorm");
    run(64'h0000000000000001, 64'h000FFFFFFFFFFFFF, "large_denorm_max");
    run(64'h000FFFFFFFFFFFFF, 64'h0000000000000000, "large_denorm_small_zero");

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_EXPONENT_ALIGNMENT =====
module tb_REQ_EXPONENT_ALIGNMENT;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg [55:0] r_diff;
  reg [10:0] r_exp;
  reg [10:0] base_exp;
  reg [55:0] base_diff;
  integer d;
  reg [10:0] ea, eb;

  // Apply operands (always opa magnitude >= opb), hold, then capture settled outputs.
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (12) @(negedge clk);
      r_diff = diff_2; r_exp = exponent_2;
      if ((^r_diff) === 1'bx || (^r_exp) === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] X on outputs"); end
    end
  endtask

  // True if v is exactly n contiguous ones starting at its MSB, then zeros.
  function automatic bit ones_pattern(input [55:0] v, input integer n);
    integer i, m;
    bit ok;
    begin
      m = -1;
      for (i = 0; i < 56; i = i + 1) if (v[i]) m = i;
      ok = (m >= 0);
      for (i = 0; i < 56; i = i + 1) begin
        if (ok) begin
          if (i > m) begin if (v[i]) ok = 0; end
          else if (i > m - n) begin if (!v[i]) ok = 0; end
          else begin if (v[i]) ok = 0; end
        end
      end
      if (m + 1 < n) ok = 0;
      ones_pattern = ok;
    end
  endfunction

  initial begin
    opa = 0; opb = 0;
    repeat (6) @(negedge clk);
    rst = 0;
    @(negedge clk);

    // equal exponents: 1.5 - 1.0 = 0.5 (one significant bit)
    apply(64'h3FF8000000000000, 64'h3FF0000000000000);
    if (!ones_pattern(r_diff, 1))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp: wrong mantissa %h", r_diff); end
    base_exp = r_exp; base_diff = r_diff;

    // 1.0 - 0.5 (d=1) gives same value 0.5 -> same result
    apply({1'b0, 11'h3FF, 52'h0}, {1'b0, 11'h3FE, 52'h0});
    if (r_diff !== base_diff || r_exp !== base_exp)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] d=1 differs from equal-exp equivalent"); end

    // equal exponents at different scale: same mantissa, exponent shifted
    apply(64'h4008000000000000, 64'h4000000000000000); // 3.0-2.0 = 1.0
    if (r_exp !== base_exp + 11'd1 || !ones_pattern(r_diff, 1))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp scale mismatch"); end
    apply(64'h5008000000000000, 64'h5000000000000000);
    if (r_exp !== base_exp + 11'h101 || !ones_pattern(r_diff, 1))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] equal exp scale2 mismatch"); end

    // normal differences: 2^k - 2^(k-d) = d ones, exponent independent of d
    ea = 11'd1023 + 11'd10;
    for (d = 1; d <= 40; d = d + 3) begin
      eb = ea - d[10:0];
      apply({1'b0, ea, 52'h0}, {1'b0, eb, 52'h0});
      if (!ones_pattern(r_diff, d))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] normal diff: wrong alignment (d=%0d) %h", d, r_diff); end
      if (d == 1) begin base_exp = r_exp; base_diff = r_diff; end
      if (r_exp !== base_exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] normal diff: exponent changed (d=%0d)", d); end
    end

    // large normal (exp=1), small denormal: effective shift 0 -> 1 one
    apply(64'h0010000000000000, 64'h0008000000000000);
    if (!ones_pattern(r_diff, 1))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp1: wrong alignment %h", r_diff); end
    if (r_exp > 11'd1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp1 exponent too large"); end

    // large exp=2, denormal small: effective diff 1 (adjusted) -> "11"
    apply(64'h0020000000000000, 64'h0008000000000000);
    if (!ones_pattern(r_diff, 2))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp2: wrong alignment (missing -1 adjust) %h", r_diff); end
    if (r_exp > 11'd2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp2 exponent too large"); end

    // large exp=3, denormal small: effective diff 2 -> "111"
    apply(64'h0030000000000000, 64'h0008000000000000);
    if (!ones_pattern(r_diff, 3))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] norm_denorm exp3: wrong alignment %h", r_diff); end

    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_MANTISSA_ALIGNMENT =====
module tb_REQ_MANTISSA_ALIGNMENT;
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

  // Reference model: align, subtract, normalize (MSB of 55-bit datapath = bit 54)
  function automatic [55:0] model(input [63:0] a, input [63:0] b);
    reg [10:0] ea, eb, el, es;
    reg [51:0] ma, mb, ml, ms;
    reg agt, ln, sn, snz, lns_d;
    reg [54:0] mi, su, sh, sh3;
    reg [55:0] d;
    reg [10:0] ed;
    integer n;
    begin
      ea = a[62:52]; eb = b[62:52];
      ma = a[51:0];  mb = b[51:0];
      agt = (ea > eb) || (ea == eb && ma >= mb);
      el = agt ? ea : eb;  es = agt ? eb : ea;
      ml = agt ? ma : mb;  ms = agt ? mb : ma;
      ln = |el;  sn = |es;
      snz = sn | (|ms);
      lns_d = ln & ~sn;
      mi = {ln, ml, 2'b00};
      su = {sn, ms, 2'b00};
      ed = el - es;
      if (lns_d) ed = ed - 11'd1;
      sh = su >> ed;
      sh3 = ((sh == 55'd0) && snz) ? 55'd1 : sh;
      d = {1'b0, mi} - {1'b0, sh3};
      n = 0;
      while (d != 56'd0 && d[54] == 1'b0 && n < 55 && n < el) begin
        d = d << 1;
        n = n + 1;
      end
      model = d;
    end
  endfunction

  task automatic check(input [63:0] a, input [63:0] b, input [127:0] name);
    reg [55:0] exp_d;
    begin
      exp_d = model(a, b);
      @(negedge clk);
      enable = 0;
      opa = a; opb = b;
      @(negedge clk);
      enable = 1;
      repeat (12) @(negedge clk);
      if ((^diff_2) === 1'bx || (^sign) === 1'bx || (^exponent_2) === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %0s outputs contain X/Z", name); end
      if (diff_2 !== exp_d)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %0s diff_2 got %h exp %h", name, diff_2, exp_d); end
    end
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // both normalized (no normalization shift needed)
    check({1'b0,11'd1030,52'h5000000000000},{1'b0,11'd1028,52'h3000000000000},"both_norm");
    check({1'b0,11'd1025,52'h0000000000001},{1'b0,11'd1024,52'hFFFFFFFFFFFFF},"both_norm2");
    check({1'b0,11'd1030,52'h0000000000000},{1'b0,11'd1030,52'h0000000000000},"both_norm_equal");
    // large denormal (both denormal)
    check({1'b0,11'd0,52'h8000000000000},{1'b0,11'd0,52'h2000000000000},"large_denorm");
    // small denormal
    check({1'b0,11'd1,52'h4000000000000},{1'b0,11'd0,52'h2000000000000},"small_denorm");
    check({1'b0,11'd5,52'h0000000000000},{1'b0,11'd0,52'h0000000000100},"small_denorm2");
    // shift makes subtrahend zero (smaller nonzero -> substitute 1)
    check({1'b0,11'd1200,52'h4000000000000},{1'b0,11'd1000,52'h0000000000001},"shift_zero");
    check({1'b0,11'd1200,52'h0000000000000},{1'b0,11'd100,52'h8000000000000},"shift_zero2");
    // shift does not zero subtrahend
    check({1'b0,11'd1030,52'h0000000000000},{1'b0,11'd1029,52'h0000000000000},"no_zero1");
    check({1'b0,11'd1030,52'hABCDE12345678},{1'b0,11'd1020,52'h1234567890ABC},"no_zero2");
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FINAL_RESULT_COMPOSITION =====
module tb_REQ_FINAL_RESULT_COMPOSITION;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),.fpu_op(fpu_op),
              .sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  task fail(input [511:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s", msg); end
    end
  endtask

  // Apply operands, hold, and let the pipeline settle
  task apply(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa=a; opb=b; enable=1;
      repeat(12) @(negedge clk);
    end
  endtask

  // Position of leading one in diff_2 (-1 if zero)
  function integer lead_pos(input [55:0] d);
    integer k;
    begin
      lead_pos = -1;
      for (k=0;k<56;k=k+1) if (d[k]) lead_pos = k;
    end
  endfunction

  // Check a subtraction giving a normal result whose true exponent (unbiased+1023) is E.
  // Value-based: exponent_2 + (leadpos-54) must equal E.
  task check_sub_normal(input [63:0] a, input [63:0] b, input integer E);
    integer p;
    integer got;
    begin
      apply(a, b);
      p = lead_pos(diff_2);
      if (diff_2[55] !== 1'b0) fail("diff_2 MSB not zero");
      if (p < 0) fail("diff_2 zero for nonzero difference");
      if (exponent_2 === 11'd0) fail("exponent_2 zero for normal result");
      got = exponent_2 + p - 54;
      if (got !== E) fail("normalized exponent/mantissa inconsistent with true result");
    end
  endtask

  integer i;
  reg [63:0] a;
  reg [10:0] e;
  reg [51:0] m;
  reg [55:0] expd;

  initial begin
    repeat(4) @(negedge clk);
    rst=0;
    // shift==55: equal operands -> zero exponent and zero diff
    apply(64'h4008000000000000, 64'h4008000000000000);
    if (exponent_2 !== 11'd0) fail("equal operands exponent_2 not zero");
    if (diff_2 !== 56'd0) fail("equal operands diff_2 not zero");
    apply(64'h0000000000000000, 64'h0000000000000000);
    if (exponent_2 !== 11'd0) fail("zero operands exponent_2 not zero");
    if (diff_2 !== 56'd0) fail("zero operands diff_2 not zero");
    // shift not 55, normal output: a - 0
    for (i=0;i<6;i=i+1) begin
      e = 11'h3FF + (i*37);
      m = 52'h123456789ABCD >> i;
      a = {1'b0, e, m};
      apply(a, 64'd0);
      expd = {1'b0,1'b1,m,2'b00};
      if (exponent_2 !== e) fail("normal exponent_2 mismatch");
      if (diff_2 !== expd) fail("normal diff_2 mismatch");
      if (sign !== 1'b0) fail("normal sign mismatch");
    end
    // real subtractions, value-consistency checks
    check_sub_normal(64'h4010000000000000, 64'h4000000000000000, 11'h400); // 4-2=2
    check_sub_normal(64'h4008000000000000, 64'h4000000000000000, 11'h3FF); // 3-2=1
    check_sub_normal(64'h4000000000000000, 64'h3FF0000000000000, 11'h3FF); // 2-1=1
    check_sub_normal(64'h4014000000000000, 64'h4008000000000000, 11'h400); // 5-3=2
    check_sub_normal(64'h3FF8000000000000, 64'h3FF0000000000000, 11'h3FE); // 1.5-1=0.5
    // normalized input, denormal output
    apply(64'h0010000000000001, 64'h0010000000000000);
    if (exponent_2 !== 11'd0) fail("denormal output exponent_2 not zero");
    if (diff_2[55] !== 1'b0) fail("denormal diff_2 MSB not zero");
    if (diff_2 === 56'd0) fail("denormal diff_2 should be nonzero");
    apply(64'h0010000000000003, 64'h0010000000000001);
    if (exponent_2 !== 11'd0) fail("denormal2 exponent_2 not zero");
    if (diff_2[55] !== 1'b0) fail("denormal2 diff_2 MSB not zero");
    if (diff_2 === 56'd0) fail("denormal2 diff_2 should be nonzero");
    $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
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
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();
    tb_REQ_EXPONENT_ALIGNMENT u_REQ_EXPONENT_ALIGNMENT();
    tb_REQ_MANTISSA_ALIGNMENT u_REQ_MANTISSA_ALIGNMENT();
    tb_REQ_FINAL_RESULT_COMPOSITION u_REQ_FINAL_RESULT_COMPOSITION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_OPERAND_SELECTION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done && u_REQ_EXPONENT_ALIGNMENT.__req_done && u_REQ_MANTISSA_ALIGNMENT.__req_done && u_REQ_FINAL_RESULT_COMPOSITION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

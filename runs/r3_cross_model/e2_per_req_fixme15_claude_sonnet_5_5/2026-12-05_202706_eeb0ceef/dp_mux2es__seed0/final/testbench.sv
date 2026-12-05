`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;
  localparam W = 8;
  reg [W-1:0] in0, in1;
  reg sel;
  wire [W-1:0] dout;
  integer i;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic apply(input [W-1:0] a, input [W-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b1;
      #1;
      if (dout !== b)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=1 in0=%h in1=%h dout=%h expected %h", a, b, dout, b); end
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #1;
    // distinct data
    apply(8'h00, 8'hFF);
    apply(8'hFF, 8'h00);
    apply(8'hAA, 8'h55);
    apply(8'h55, 8'hAA);
    apply(8'h12, 8'h34);
    apply(8'h01, 8'h80);
    // same data
    apply(8'h00, 8'h00);
    apply(8'hFF, 8'hFF);
    apply(8'hA5, 8'hA5);
    // in1 changes alone
    for (i = 0; i < 8; i = i + 1) apply(8'h3C, 8'h01 << i);
    // in0 changes alone, dout must stay in1
    for (i = 0; i < 8; i = i + 1) apply(8'h01 << i, 8'hC3);
    // random
    for (i = 0; i < 200; i = i + 1) apply($random, $random);
    // sel toggled 0 -> 1 transitions to in1
    for (i = 0; i < 20; i = i + 1) begin
      in0 = $random; in1 = $random; sel = 0;
      #1;
      if (dout !== in0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=0 sanity dout=%h expected %h", dout, in0); end
      sel = 1;
      #1;
      if (dout !== in1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] after sel rise dout=%h expected %h", dout, in1); end
    end
    $display("PASS: [REQ_SEL_HIGH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;
  localparam W = 8;
  reg  [W-1:0] in0, in1;
  reg          sel;
  wire [W-1:0] dout;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic apply_check(input [W-1:0] a, input [W-1:0] b, input s);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== (s ? b : a))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] sel=%b in0=%h in1=%h dout=%h expected=%h",
               s, a, b, dout, (s ? b : a)); end
      #5;
    end
  endtask

  integer i;
  reg [W-1:0] r0, r1;

  initial begin
    // distinct data, sel low
    apply_check(8'h00, 8'hFF, 1'b0);
    apply_check(8'hFF, 8'h00, 1'b0);
    apply_check(8'hA5, 8'h5A, 1'b0);
    apply_check(8'h5A, 8'hA5, 1'b0);
    apply_check(8'h01, 8'h80, 1'b0);
    apply_check(8'h80, 8'h01, 1'b0);
    // same data, sel low
    apply_check(8'h00, 8'h00, 1'b0);
    apply_check(8'hFF, 8'hFF, 1'b0);
    apply_check(8'h3C, 8'h3C, 1'b0);
    // random distinct
    for (i = 0; i < 200; i = i + 1) begin
      r0 = $urandom;
      r1 = $urandom;
      if (r1 == r0) r1 = ~r0;
      apply_check(r0, r1, 1'b0);
    end
    // random same
    for (i = 0; i < 50; i = i + 1) begin
      r0 = $urandom;
      apply_check(r0, r0, 1'b0);
    end
    // in0 changes while sel low; in1 toggling must not affect dout
    sel = 0; in0 = 8'h11; in1 = 8'h22; #5;
    for (i = 0; i < 20; i = i + 1) begin
      in1 = $urandom; #5;
      if (dout !== in0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] dout affected by in1 change"); end
      in0 = $urandom; #5;
      if (dout !== in0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] dout did not follow in0 change"); end
    end
    // sel 1 -> 0 transition returns to in0
    apply_check(8'hC3, 8'h3C, 1'b1);
    apply_check(8'hC3, 8'h3C, 1'b0);

    $display("PASS: [REQ_SEL_LOW]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;
  localparam W = 8;
  reg  [W-1:0] in0, in1;
  reg          sel;
  wire [W-1:0] dout;
  integer i, k;
  reg [W-1:0] v;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check_eq(input reg s, input [W-1:0] val, input [255:0] name);
    begin
      sel = s;
      in0 = val;
      in1 = val;
      #5;
      if (dout !== val)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %0s sel=%b in=%h dout=%h", name, s, val, dout); end
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 1'b0;
    #5;
    // Sanity: normal selection works
    in0 = 8'hA5; in1 = 8'h5A; sel = 0; #5;
    if (dout !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=0 select in0"); end
    sel = 1; #5;
    if (dout !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=1 select in1"); end

    // Directed patterns
    for (k = 0; k < 2; k = k + 1) begin
      check_eq(1'bx, 8'h00, "x_zeros");
      check_eq(1'bx, 8'hFF, "x_ones");
      check_eq(1'bx, 8'hAA, "x_alt");
      check_eq(1'bx, 8'h55, "x_alt2");
      check_eq(1'bz, 8'h00, "z_zeros");
      check_eq(1'bz, 8'hFF, "z_ones");
      check_eq(1'bz, 8'hAA, "z_alt");
      check_eq(1'bz, 8'h55, "z_alt2");
    end

    // Random values, and transitions from defined sel into undefined sel
    for (i = 0; i < 100; i = i + 1) begin
      v = $random;
      sel = i[0]; in0 = v; in1 = ~v; #2;
      check_eq(1'bx, v, "rand_x");
      sel = i[0]; in0 = v; in1 = ~v; #2;
      check_eq(1'bz, v, "rand_z");
    end

    // Equal inputs change while sel stays X
    sel = 1'bx;
    for (i = 0; i < 20; i = i + 1) begin
      v = $random;
      in0 = v; in1 = v; #5;
      if (dout !== v) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] dynamic x change"); end
    end

    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;
  reg [7:0] in0, in1;
  reg sel;
  wire [7:0] dout;
  reg in0_1, in1_1;
  wire dout_1;

  dp_mux2es #(.SIZE(8)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));
  dp_mux2es #(.SIZE(1)) dut1 (.dout(dout_1), .in0(in0_1), .in1(in1_1), .sel(sel));

  task automatic chk(input [7:0] a, input [7:0] b, input s);
    begin
      // legal select first
      sel = 1'b0; in0 = a; in1 = b; in0_1 = a[0]; in1_1 = b[0];
      #5;
      if (dout !== a) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=0 baseline mismatch"); end
      sel = 1'b1; #5;
      if (dout !== b) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=1 baseline mismatch"); end
      sel = s; #5;
      if (dout !== 8'bxxxxxxxx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] dout not all X for sel=%b in0=%h in1=%h dout=%b", s, a, b, dout); end
      if (a[0] !== b[0] && dout_1 !== 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] 1-bit dout not X for sel=%b", s); end
    end
  endtask

  integer i, k;
  reg [7:0] ra, rb;
  reg s;

  initial begin
    for (k = 0; k < 2; k = k + 1) begin
      s = (k == 0) ? 1'bx : 1'bz;
      chk(8'h00, 8'hFF, s);
      chk(8'hFF, 8'h00, s);
      chk(8'hAA, 8'h55, s);
      chk(8'h55, 8'hAA, s);
      chk(8'h01, 8'h00, s);
      chk(8'h80, 8'h00, s);
      chk(8'h00, 8'h01, s);
      chk(8'h12, 8'h13, s);
      for (i = 0; i < 40; i = i + 1) begin
        ra = $urandom;
        rb = $urandom;
        if (ra == rb) rb = ~ra;
        // keep bit0 differing for the 1-bit instance check
        if (ra[0] == rb[0]) rb[0] = ~ra[0];
        chk(ra, rb, s);
      end
    end
    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module dp_mux2es_combined_tb;
    tb_REQ_SEL_HIGH u_REQ_SEL_HIGH();
    tb_REQ_SEL_LOW u_REQ_SEL_LOW();
    tb_REQ_DEFAULT_EQUAL_INPUTS u_REQ_DEFAULT_EQUAL_INPUTS();
    tb_REQ_DEFAULT_UNEQUAL_INPUTS u_REQ_DEFAULT_UNEQUAL_INPUTS();

    initial begin
        wait (u_REQ_SEL_HIGH.__req_done && u_REQ_SEL_LOW.__req_done && u_REQ_DEFAULT_EQUAL_INPUTS.__req_done && u_REQ_DEFAULT_UNEQUAL_INPUTS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

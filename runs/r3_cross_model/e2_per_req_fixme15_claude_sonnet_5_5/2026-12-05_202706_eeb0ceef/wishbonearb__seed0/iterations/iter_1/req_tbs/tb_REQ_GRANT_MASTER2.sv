`timescale 1ns/1ps
module tb_REQ_GRANT_MASTER2;
  reg clk = 0, rst = 1;
  reg [7:0] a0, d0, a1, d1, a2, d2;
  reg s0, w0, r0, s1, w1, r1, s2, w2, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  task fail(input [8*64-1:0] msg);
    $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %0s", msg);
  endtask

  task tick;
    begin
      @(posedge clk); #1;
    end
  endtask

  task check_m2_out;
    begin
      if (g2 !== 1'b1) fail("gnt2 not held");
      if (g0 !== 1'b0 || g1 !== 1'b0) fail("other grants asserted");
      if (ao !== a2) fail("addr_o mismatch");
      if (dout !== d2) fail("data_o mismatch");
      if (so !== s2) fail("stb_o mismatch");
      if (wo !== w2) fail("we_o mismatch");
    end
  endtask

  task do_reset;
    begin
      r0 = 0; r1 = 0; r2 = 0;
      rst = 1; tick; tick; rst = 0;
    end
  endtask

  task wait_g2;
    integer i;
    begin
      i = 0;
      while (g2 !== 1'b1 && i < 10) begin tick; i = i + 1; end
      if (g2 !== 1'b1) fail("gnt2 never granted");
    end
  endtask

  // mode 0: release with no other requests, then verify idle
  // mode 1: release with req0 and req1 pending -> gnt0 expected
  // mode 2: release with only req1 pending -> gnt1 expected (no gnt2)
  task run(input [7:0] av, input [7:0] dv, input sv, input wv,
           input contend, input integer mode);
    integer i;
    begin
      do_reset;
      a2 = av; d2 = dv; s2 = sv; w2 = wv;
      r2 = 1;
      wait_g2;
      check_m2_out;
      if (contend) begin
        r0 = 1; r1 = 1;
        a0 = ~av; d0 = ~dv; s0 = ~sv; w0 = ~wv;
        a1 = av ^ 8'h5A; d1 = dv ^ 8'hA5; s1 = ~sv; w1 = ~wv;
      end
      for (i = 0; i < 6; i = i + 1) begin
        tick; check_m2_out;
      end
      // input change while granted
      a2 = av ^ 8'hFF; d2 = dv ^ 8'h0F; s2 = ~sv; w2 = ~wv;
      #1; check_m2_out;
      // release
      r2 = 0;
      if (mode == 0) begin r0 = 0; r1 = 0; end
      else if (mode == 1) begin
        r0 = 1; r1 = 1;
        a0 = 8'h81; d0 = 8'h18; s0 = 1; w0 = 1;
      end else begin
        r0 = 0; r1 = 1;
        a1 = 8'h42; d1 = 8'h24; s1 = 1; w1 = 0;
      end
      tick;
      if (g2 !== 1'b0) fail("gnt2 not deasserted after release");
      if (mode == 1) begin
        i = 0;
        while (g0 !== 1'b1 && i < 4) begin tick; i = i + 1; end
        if (g0 !== 1'b1) fail("gnt0 expected after release (REQ_0)");
        if (g1 !== 1'b0 || g2 !== 1'b0) fail("multiple grants");
        if (ao !== 8'h81 || dout !== 8'h18 || so !== 1'b1 || wo !== 1'b1)
          fail("master0 outputs not selected");
      end else if (mode == 2) begin
        i = 0;
        while (g1 !== 1'b1 && i < 6) begin tick; i = i + 1; end
        if (g1 !== 1'b1) fail("gnt1 expected after release");
        if (g0 !== 1'b0 || g2 !== 1'b0) fail("multiple grants");
      end else begin
        tick; tick;
        if (g0 !== 1'b0 || g1 !== 1'b0 || g2 !== 1'b0)
          fail("grant asserted with no requests");
      end
      r0 = 0; r1 = 0; r2 = 0;
      tick; tick; tick;
    end
  endtask

  initial begin
    a0 = 0; d0 = 0; s0 = 0; w0 = 0; r0 = 0;
    a1 = 0; d1 = 0; s1 = 0; w1 = 0; r1 = 0;
    a2 = 0; d2 = 0; s2 = 0; w2 = 0; r2 = 0;
    tick;
    run(8'hC3, 8'h3C, 1, 1, 0, 0);
    run(8'h12, 8'h34, 1, 0, 1, 1);
    run(8'hFF, 8'h00, 0, 1, 1, 1);
    run(8'h00, 8'hFF, 1, 1, 0, 2);
    run(8'hA7, 8'h5E, 1, 0, 1, 0);
    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end

  initial begin
    #200000 $fatal(1, "FAIL: [REQ_GRANT_MASTER2] timeout");
  end
endmodule

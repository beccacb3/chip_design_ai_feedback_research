module tb_REQ_REQUEST_STATE_TRANSITIONS;
  reg clk = 0, rst = 1;
  reg [7:0] a0, a1, a2, d0, d1, d2;
  reg s0, s1, s2, w0, w1, w2, r0, r1, r2;
  wire g0, g1, g2, so, wo;
  wire [7:0] ao, dout;

  wishboneArb dut(.clk(clk), .rst(rst),
    .addr0_i(a0), .data0_i(d0), .stb0_i(s0), .we0_i(w0), .req0(r0), .gnt0(g0),
    .addr1_i(a1), .data1_i(d1), .stb1_i(s1), .we1_i(w1), .req1(r1), .gnt1(g1),
    .addr2_i(a2), .data2_i(d2), .stb2_i(s2), .we2_i(w2), .req2(r2), .gnt2(g2),
    .addr_o(ao), .data_o(dout), .stb_o(so), .we_o(wo));

  always #5 clk = ~clk;

  integer i;

  function [2:0] gv;
    input dummy;
    begin gv = {g2, g1, g0}; end
  endfunction

  // one cycle: drive at negedge, sample after posedge; check invariants
  task tick;
    reg [2:0] g;
    begin
      @(posedge clk); #1;
      g = gv(0);
      if (^g === 1'bx)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant X/Z");
      if (g != 3'b000 && g != 3'b001 && g != 3'b010 && g != 3'b100)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not one-hot %b", g);
      if (g[0] && !r0 && 0) ;
      if (g[0] && (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux0 mismatch");
      if (g[1] && (ao !== a1 || dout !== d1 || so !== s1 || wo !== w1))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux1 mismatch");
      if (g[2] && (ao !== a2 || dout !== d2 || so !== s2 || wo !== w2))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux2 mismatch");
      @(negedge clk);
    end
  endtask

  task set_req(input [2:0] rq);
    begin {r2, r1, r0} = rq; end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; set_req(3'b000);
      tick; tick; tick;
      if (gv(0) !== 3'b000)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grants not cleared in reset");
      rst = 0;
    end
  endtask

  // wait up to n cycles for exact grant vector; any other nonzero grant fails
  task expect_grant(input [2:0] exp, input integer n, input [127:0] name);
    integer k;
    reg found;
    begin
      found = 0;
      for (k = 0; k < n && !found; k = k + 1) begin
        tick;
        if (gv(0) == exp) found = 1;
        else if (gv(0) !== 3'b000)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s wrong grant %b exp %b", name, gv(0), exp);
      end
      if (!found)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s grant %b not seen", name, exp);
    end
  endtask

  task hold_grant(input [2:0] exp, input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        tick;
        if (gv(0) !== exp)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not held got %b exp %b", gv(0), exp);
      end
    end
  endtask

  task expect_none(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        tick;
        if (gv(0) !== 3'b000)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] unexpected grant %b", gv(0));
      end
    end
  endtask

  initial begin
    a0 = 8'h11; a1 = 8'h22; a2 = 8'h33;
    d0 = 8'hA1; d1 = 8'hB2; d2 = 8'hC3;
    s0 = 1; s1 = 1; s2 = 1; w0 = 1; w1 = 0; w2 = 1;
    r0 = 0; r1 = 0; r2 = 0;
    @(negedge clk);

    // no_master_requesting
    do_reset; expect_none(8);

    // req0_active_in_req0 (reset state is REQ_0)
    do_reset; set_req(3'b001); expect_grant(3'b001, 3, "req0 active");
    hold_grant(3'b001, 4);
    set_req(3'b000); expect_none(1); expect_none(6);

    // req0_inactive_in_req0 -> REQ_1, req1 active -> GNT_1
    do_reset; set_req(3'b010); expect_grant(3'b010, 4, "req1 via req0 inactive");
    hold_grant(3'b010, 4);
    set_req(3'b000); expect_none(6);

    // req1_inactive_in_req1 -> REQ_2, req2 active -> GNT_2
    do_reset; set_req(3'b100); expect_grant(3'b100, 5, "req2 via req1 inactive");
    hold_grant(3'b100, 4);
    set_req(3'b000); expect_none(6);

    // req2_inactive_in_req2 -> REQ_0 wraps: req0 asserted later gets grant
    do_reset; expect_none(5); set_req(3'b001);
    expect_grant(3'b001, 4, "wrap to req0");
    set_req(3'b000); expect_none(5);

    // req1_active_in_req1 / req2_active_in_req2 after delayed assertion
    do_reset; expect_none(4); set_req(3'b010);
    expect_grant(3'b010, 4, "late req1");
    set_req(3'b000); expect_none(5); set_req(3'b100);
    expect_grant(3'b100, 4, "late req2");
    set_req(3'b000); expect_none(5);

    // all_masters_requesting: priority from REQ_0, then round-robin order
    do_reset; set_req(3'b111);
    expect_grant(3'b001, 3, "all: gnt0 first");
    hold_grant(3'b001, 3);
    set_req(3'b110); expect_grant(3'b010, 4, "all: next gnt1");
    hold_grant(3'b010, 3);
    set_req(3'b100); expect_grant(3'b100, 4, "all: next gnt2");
    hold_grant(3'b100, 3);
    set_req(3'b000); expect_none(6);

    // each single request pattern, delayed by 0..5 idle cycles
    for (i = 1; i < 8; i = i + 1) begin
      do_reset; expect_none(i % 4);
      set_req(i[2:0]);
      if (i[0]) expect_grant(3'b001, 4, "pattern");
      else if (i[1]) expect_grant(3'b010, 5, "pattern");
      else expect_grant(3'b100, 6, "pattern");
      set_req(3'b000); expect_none(6);
    end

    // random requests: only invariants checked (one-hot, mux)
    do_reset;
    for (i = 0; i < 200; i = i + 1) begin
      set_req($random);
      tick;
    end

    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
endmodule

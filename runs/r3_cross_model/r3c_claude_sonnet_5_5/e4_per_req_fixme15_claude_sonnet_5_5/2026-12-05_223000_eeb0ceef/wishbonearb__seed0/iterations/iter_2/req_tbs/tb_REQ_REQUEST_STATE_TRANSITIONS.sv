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

  // reference model: st 0..2 = REQ_0..2, 3..5 = GNT_0..2
  integer st;
  reg model_valid;   // cleared after first grant release (post-release order not strictly checked)
  integer i, j;
  reg [2:0] g, eg;
  reg [2:0] rq_now;
  integer seen_grant [0:2];
  integer seen_pass  [0:2];

  task model_step;
    begin
      rq_now = {r2, r1, r0};
      if (rst) st = 0;
      else if (st < 3) begin
        if (rq_now[st]) st = st + 3;
        else st = (st == 2) ? 0 : st + 1;
      end else begin
        if (!rq_now[st-3]) begin
          model_valid = 0;   // release: stop strict modelling until reset
          st = (st == 5) ? 0 : st - 2;
        end
      end
    end
  endtask

  task tick;
    begin
      if (model_valid) model_step;
      @(posedge clk); #1;
      g = {g2, g1, g0};
      if (^g === 1'bx)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant X/Z");
      if (g != 3'b000 && g != 3'b001 && g != 3'b010 && g != 3'b100)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not one-hot %b", g);
      if (model_valid) begin
        eg = 3'b000;
        if (st >= 3) eg[st-3] = 1'b1;
        if (g !== eg)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant %b expected %b (model state %0d, req %b)", g, eg, st, rq_now);
        if (st >= 3) seen_grant[st-3] = 1;
      end
      if (g[0] && (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux0 mismatch");
      if (g[1] && (ao !== a1 || dout !== d1 || so !== s1 || wo !== w1))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux1 mismatch");
      if (g[2] && (ao !== a2 || dout !== d2 || so !== s2 || wo !== w2))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux2 mismatch");
      @(negedge clk);
    end
  endtask

  task ticks(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) tick;
    end
  endtask

  task set_req(input [2:0] rq);
    begin {r2, r1, r0} = rq; end
  endtask

  task do_reset;
    begin
      rst = 1; set_req(3'b000);
      model_valid = 1;
      ticks(2);
      if ({g2, g1, g0} !== 3'b000)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grants not cleared in reset");
      rst = 0;
    end
  endtask

  initial begin
    a0 = 8'h11; a1 = 8'h22; a2 = 8'h33;
    d0 = 8'hA1; d1 = 8'hB2; d2 = 8'hC3;
    s0 = 1; s1 = 0; s2 = 1; w0 = 1; w1 = 0; w2 = 1;
    r0 = 0; r1 = 0; r2 = 0;
    st = 0; model_valid = 1;
    for (i = 0; i < 3; i = i + 1) begin seen_grant[i] = 0; seen_pass[i] = 0; end
    @(negedge clk);

    // no_master_requesting: grants stay low while cycling REQ_0..2
    do_reset; ticks(12);

    // all request patterns applied at every idle phase (0..5 cycles after reset)
    for (i = 0; i < 8; i = i + 1) begin
      for (j = 0; j < 6; j = j + 1) begin
        do_reset;
        ticks(j);
        set_req(i[2:0]);
        ticks(8);             // grant (if any) checked every cycle against model
        // vary non-granted masters' data while holding
        a0 = a0 + 1; d1 = d1 + 3; a2 = a2 ^ 8'h5A; s1 = ~s1; w0 = ~w0;
        ticks(3);
        if (i != 0 && (^{g2, g1, g0} === 1'bx || {g2, g1, g0} == 3'b000) && model_valid)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] no grant with request %b", i[2:0]);
        // release; afterwards only one-hot and mux invariants
        set_req(3'b000);
        ticks(6);
      end
    end

    // coverage confirmation: each grant state was actually reached and checked
    if (!(seen_grant[0] && seen_grant[1] && seen_grant[2]))
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] not all grant states exercised");

    // random requests: invariants only
    do_reset;
    model_valid = 0;
    for (i = 0; i < 200; i = i + 1) begin
      set_req($random);
      tick;
    end

    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
endmodule

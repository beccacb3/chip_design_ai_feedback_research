module tb_REQ_REQUEST_STATE_TRANSITIONS;
  reg clk = 0, rst = 1;
  reg req0 = 0, req1 = 0, req2 = 0;
  wire gnt0, gnt1, gnt2;
  wire [7:0] addr_o, data_o;
  wire stb_o, we_o;

  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(8'hA0), .data0_i(8'hD0), .stb0_i(1'b1), .we0_i(1'b1), .req0(req0), .gnt0(gnt0),
    .addr1_i(8'hA1), .data1_i(8'hD1), .stb1_i(1'b1), .we1_i(1'b0), .req1(req1), .gnt1(gnt1),
    .addr2_i(8'hA2), .data2_i(8'hD2), .stb2_i(1'b1), .we2_i(1'b1), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o));

  always #5 clk = ~clk;

  integer i, k, ph, m;
  reg [2:0] g;
  reg [2:0] pat;
  reg found;

  task set_req(input [2:0] p);
    begin
      req0 = p[0]; req1 = p[1]; req2 = p[2];
    end
  endtask

  task chk_onehot0;
    begin
      g = {gnt2, gnt1, gnt0};
      if (g !== 3'b000 && g !== 3'b001 && g !== 3'b010 && g !== 3'b100)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grants not one-hot/zero: %b", g);
    end
  endtask

  // check mux outputs for granted master index mi
  task chk_mux(input integer mi);
    reg [7:0] ea, ed;
    reg ew;
    begin
      ea = 8'hA0 + mi;
      ed = 8'hD0 + mi;
      ew = (mi == 1) ? 1'b0 : 1'b1;
      if (addr_o !== ea) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] addr_o wrong for master %0d", mi);
      if (data_o !== ed) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] data_o wrong for master %0d", mi);
      if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] stb_o wrong for master %0d", mi);
      if (we_o !== ew) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] we_o wrong for master %0d", mi);
    end
  endtask

  // Reset with pattern applied; FSM starts in REQ_0 on release.
  // First grant must equal expected (one-hot value), then held.
  task run_case(input [2:0] p, input [2:0] exp_first);
    integer mi;
    begin
      @(negedge clk);
      rst = 1; set_req(p);
      @(negedge clk); @(negedge clk);
      rst = 0;
      found = 0;
      for (k = 0; k < 8; k = k + 1) begin
        @(negedge clk);
        chk_onehot0;
        if (!found && g !== 3'b000) begin
          found = 1;
          if (g !== exp_first)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] pattern %b first grant %b expected %b", p, g, exp_first);
        end
        if (found && g !== exp_first)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not held pattern %b: %b", p, g);
      end
      if (!found)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] no grant for pattern %b", p);
      mi = (exp_first == 3'b001) ? 0 : (exp_first == 3'b010) ? 1 : 2;
      chk_mux(mi);
    end
  endtask

  // Single request asserted at arbitrary FSM phase after reset
  task phase_test(input integer mm, input integer phase);
    reg [2:0] eg;
    begin
      eg = 3'b001 << mm;
      @(negedge clk);
      rst = 1; set_req(3'b000);
      @(negedge clk); @(negedge clk);
      rst = 0;
      repeat (phase) begin
        @(negedge clk);
        if ({gnt2, gnt1, gnt0} !== 3'b000)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant without request");
      end
      @(negedge clk);
      set_req(eg);
      found = 0;
      for (k = 0; k < 8; k = k + 1) begin
        @(negedge clk);
        chk_onehot0;
        if (g === eg) found = 1;
        else if (g !== 3'b000)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] wrong grant %b for master %0d", g, mm);
        if (found && g !== eg)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant dropped while req high, master %0d", mm);
      end
      if (!found)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] master %0d not granted (phase %0d)", mm, phase);
      chk_mux(mm);
      set_req(3'b000);
      repeat (3) @(negedge clk);
      if ({gnt2, gnt1, gnt0} !== 3'b000)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not released for %0d", mm);
    end
  endtask

  // After a grant is held, drop that master's req; next requester in round-robin gets it
  task handoff(input [2:0] p, input [2:0] first, input [2:0] second);
    reg [2:0] np;
    begin
      run_case(p, first);
      np = p & ~first;
      set_req(np);
      found = 0;
      for (k = 0; k < 8; k = k + 1) begin
        @(negedge clk);
        chk_onehot0;
        if (g === first)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant %b persists after its req dropped", first);
        if (!found && g !== 3'b000) begin
          found = 1;
          if (g !== second)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] handoff from %b gave %b expected %b", first, g, second);
        end
        if (found && g !== second)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] handoff grant unstable %b", g);
      end
      if (!found)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] no handoff after %b", first);
    end
  endtask

  initial begin
    // no master requesting
    @(negedge clk);
    rst = 1; set_req(3'b000);
    @(negedge clk); @(negedge clk);
    rst = 0;
    for (i = 0; i < 12; i = i + 1) begin
      @(negedge clk);
      if ({gnt2, gnt1, gnt0} !== 3'b000)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant with no requests");
    end

    // from REQ_0 after reset: active/inactive transitions
    run_case(3'b001, 3'b001); // req0 active in REQ_0
    run_case(3'b010, 3'b010); // req0 inactive, req1 active in REQ_1
    run_case(3'b100, 3'b100); // req0,req1 inactive, req2 active in REQ_2
    run_case(3'b110, 3'b010); // req0 inactive, REQ_1 active beats req2
    run_case(3'b111, 3'b001); // all requesting: REQ_0 state -> master 0
    run_case(3'b011, 3'b001);
    run_case(3'b101, 3'b001);

    // single requests at different FSM phases
    for (i = 0; i < 3; i = i + 1)
      for (ph = 0; ph < 3; ph = ph + 1)
        phase_test(i, ph);

    // handoffs in round-robin order
    handoff(3'b111, 3'b001, 3'b010);
    handoff(3'b110, 3'b010, 3'b100);
    handoff(3'b101, 3'b001, 3'b100);

    // back to idle, no spurious grants
    set_req(3'b000);
    repeat (6) @(negedge clk);
    if ({gnt2, gnt1, gnt0} !== 3'b000)
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not released at end");

    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
endmodule

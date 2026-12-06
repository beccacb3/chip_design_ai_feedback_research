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

  integer i, k, ph;
  reg [2:0] g;
  reg found;

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; req0 = 0; req1 = 0; req2 = 0;
      @(negedge clk); @(negedge clk);
      rst = 0;
    end
  endtask

  task chk_onehot0;
    begin
      g = {gnt2, gnt1, gnt0};
      if (g !== 3'b000 && g !== 3'b001 && g !== 3'b010 && g !== 3'b100)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grants not one-hot/zero: %b", g);
    end
  endtask

  // single request at phase ph after reset
  task single_test(input integer m, input integer phase);
    begin
      do_reset;
      repeat (phase) begin
        @(negedge clk);
        if ({gnt2, gnt1, gnt0} !== 3'b000)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant without request");
      end
      @(negedge clk);
      req0 = (m == 0); req1 = (m == 1); req2 = (m == 2);
      found = 0;
      for (k = 0; k < 6; k = k + 1) begin
        @(negedge clk);
        chk_onehot0;
        if (g === (3'b001 << m)) found = 1;
        else if (g !== 3'b000)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] wrong grant %b for master %0d", g, m);
      end
      if (!found)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] master %0d not granted", m);
      // still held
      if (g !== (3'b001 << m))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not held for %0d", m);
      // mux check
      if (addr_o !== (8'hA0 + m))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] addr_o mux wrong for %0d", m);
      // release
      req0 = 0; req1 = 0; req2 = 0;
      repeat (2) @(negedge clk);
      if ({gnt2, gnt1, gnt0} !== 3'b000)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant not released for %0d", m);
    end
  endtask

  initial begin
    // no master requesting
    do_reset;
    for (i = 0; i < 12; i = i + 1) begin
      @(negedge clk);
      if ({gnt2, gnt1, gnt0} !== 3'b000)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant with no requests");
    end

    // single requests at different FSM phases (active and inactive states)
    for (i = 0; i < 3; i = i + 1)
      for (ph = 0; ph < 3; ph = ph + 1)
        single_test(i, ph);

    // all masters requesting: master 0 wins first, always one-hot
    do_reset;
    @(negedge clk);
    req0 = 1; req1 = 1; req2 = 1;
    found = 0;
    for (k = 0; k < 6; k = k + 1) begin
      @(negedge clk);
      chk_onehot0;
      if (g !== 3'b000 && !found) begin
        found = 1;
        if (g !== 3'b001)
          $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] master0 not first with all requesting");
      end
    end
    if (!found)
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] no grant with all requesting");
    if (g !== 3'b001)
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] master0 not held");

    // drop req0: grant moves on to another requester or none, one-hot
    req0 = 0;
    found = 0;
    for (k = 0; k < 8; k = k + 1) begin
      @(negedge clk);
      chk_onehot0;
      if (g[1] || g[2]) found = 1;
      if (g[0])
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt0 persists after req0 low");
    end
    if (!found)
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] no handoff to next master");

    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
endmodule

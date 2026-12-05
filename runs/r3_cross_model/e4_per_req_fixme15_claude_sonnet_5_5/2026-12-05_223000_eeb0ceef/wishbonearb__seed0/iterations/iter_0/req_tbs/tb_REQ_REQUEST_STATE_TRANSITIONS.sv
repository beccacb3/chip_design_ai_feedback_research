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

  integer st; // 0..2 REQ, 3..5 GNT
  integer i;

  task model_step;
    begin
      case (st)
        0: st = r0 ? 3 : 1;
        1: st = r1 ? 4 : 2;
        2: st = r2 ? 5 : 0;
        3: st = r0 ? 3 : 1;
        4: st = r1 ? 4 : 2;
        5: st = r2 ? 5 : 0;
        default: st = 0;
      endcase
    end
  endtask

  task check;
    begin
      if (g0 !== (st == 3) || g1 !== (st == 4) || g2 !== (st == 5))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grant mismatch st=%0d g=%b%b%b req=%b%b%b",
               st, g0, g1, g2, r0, r1, r2);
      if (st == 3 && (ao !== a0 || dout !== d0 || so !== s0 || wo !== w0))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux0 mismatch");
      if (st == 4 && (ao !== a1 || dout !== d1 || so !== s1 || wo !== w1))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux1 mismatch");
      if (st == 5 && (ao !== a2 || dout !== d2 || so !== s2 || wo !== w2))
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] mux2 mismatch");
    end
  endtask

  // apply reqs, run n cycles checking each
  task run(input [2:0] rq, input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clk);
        {r2, r1, r0} = rq;
        @(posedge clk);
        model_step;
        #1 check;
      end
    end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; {r2, r1, r0} = 3'b000;
      @(posedge clk); #1;
      if (g0 !== 0 || g1 !== 0 || g2 !== 0)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] grants not cleared in reset");
      @(negedge clk);
      rst = 0;
      st = 0;
    end
  endtask

  initial begin
    a0 = 8'h11; a1 = 8'h22; a2 = 8'h33;
    d0 = 8'hA1; d1 = 8'hB2; d2 = 8'hC3;
    s0 = 1; s1 = 1; s2 = 1; w0 = 1; w1 = 0; w2 = 1;
    r0 = 0; r1 = 0; r2 = 0;
    st = 0;
    repeat (2) @(posedge clk);
    do_reset;
    // each pattern from reset, held, then varied
    for (i = 0; i < 8; i = i + 1) begin
      do_reset;
      run(i[2:0], 6);
      run(3'b000, 4);
    end
    // req only when state aligned/misaligned: single-cycle pulses
    for (i = 0; i < 3; i = i + 1) begin
      do_reset;
      run(3'b000, i);
      run(3'b001 << i, 1);
      run(3'b000, 4);
    end
    // random sequences
    do_reset;
    for (i = 0; i < 300; i = i + 1)
      run($random, 1);
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
endmodule

`timescale 1ns/1ps
module tb;
  localparam BW = 32;
  localparam TW = BW-1;
  reg i_clk = 0, i_rst = 1, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(.i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we), .i_wb_data(i_wb_data),
    .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall), .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  // reference model
  reg m_run = 0, m_int = 0, m_ar = 0, m_ack = 0;
  reg [TW-1:0] m_val = 0, m_rel = 0;
  reg valid = 0;   // ack/int/stall checks enabled
  reg dvalid = 0;  // data checks enabled (state defined by a write)
  reg wbw;
  reg [TW-1:0] dec_ones;
  integer ints = 0;
  integer reloads = 0;

  always @(posedge i_clk) begin
    wbw = i_wb_cyc & i_wb_stb & i_wb_we;
    dec_ones = {TW{1'b1}};
    if (wbw) m_val <= i_wb_data[TW-1:0];
    else if (m_run && i_ce) begin
      if (!m_int) m_val <= m_val + dec_ones;
      else if (m_ar) m_val <= m_rel;
    end
    if (i_rst) m_run <= 0;
    else if (wbw) m_run <= |i_wb_data[TW-1:0];
    else if (m_int && !m_ar) m_run <= 0;
    if (i_rst) m_int <= 0;
    else if (i_ce) m_int <= m_run && (m_val == 1);
    else m_int <= 0;
    if (wbw) m_ar <= i_wb_data[BW-1];
    if (wbw && i_wb_data[BW-1] && (|i_wb_data[TW-1:0])) m_rel <= i_wb_data[TW-1:0];
    m_ack <= i_wb_cyc & i_wb_stb;
    if (i_rst) dvalid <= 0;
    else if (wbw) dvalid <= 1;
  end

  // checker at negedge
  always @(negedge i_clk) begin
    if (valid) begin
      if (o_wb_stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0");
      if (o_wb_ack !== m_ack) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack %b exp %b", o_wb_ack, m_ack);
      if (o_int !== m_int) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] int %b exp %b", o_int, m_int);
      if (dvalid && (o_wb_data !== {m_ar, m_val}))
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] data %h exp %h", o_wb_data, {m_ar, m_val});
      if (o_int) ints = ints + 1;
    end
  end

  task wr(input [BW-1:0] d);
    begin
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(negedge i_clk); #1;
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
    end
  endtask
  task wr_partial(input c, input s, input w, input [BW-1:0] d);
    begin
      i_wb_cyc = c; i_wb_stb = s; i_wb_we = w; i_wb_data = d;
      @(negedge i_clk); #1;
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
    end
  endtask
  task idle(input integer n);
    integer k;
    begin for (k = 0; k < n; k = k + 1) begin @(negedge i_clk); #1; end end
  endtask

  integer i;
  reg [2:0] low3;
  reg hb;
  reg [BW-1:0] rd;
  initial begin
    #1;
    repeat (2) @(negedge i_clk);
    #1; i_rst = 1;
    idle(2);
    i_rst = 0; i_ce = 1;
    wr(32'd0);            // initialize state via legal write
    valid = 1;
    idle(3);
    wr(32'd5); idle(12);                       // one-shot
    wr(32'd6); idle(2); i_ce = 0; idle(5); i_ce = 1; idle(10); // ce pause
    wr(32'd0); idle(5);                        // zero value
    wr({1'b1, 31'd4}); idle(30);               // auto reload
    if (ints == 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no interrupt in reload mode");
    wr({1'b1, 31'd0}); idle(5);                // zero value stops timer
    wr({1'b0, 31'd3}); idle(10);               // one-shot, no reload
    wr({1'b1, 31'd7});
    wr_partial(1,1,0,32'd2); wr_partial(0,1,1,32'd2); wr_partial(1,0,1,32'd2);
    idle(5);
    wr({1'b1, 31'd6}); idle(3); i_rst = 1; idle(2); i_rst = 0; idle(4);
    wr({1'b1, 31'd5}); idle(8);                // redefine state after reset
    wr(32'd1); idle(5);
    wr({1'b1, 31'd1}); idle(10);
    wr({1'b1, 31'd2}); idle(10);
    wr(32'h7FFFFFFF); idle(4);                 // wide value
    wr(32'hC0000003); idle(12);
    wr(32'd2); idle(1); i_ce = 0; idle(4); i_ce = 1; idle(5);
    // random
    for (i = 0; i < 3000; i = i + 1) begin
      i_ce = ($urandom % 4) != 0;
      i_rst = ($urandom % 100) == 0;
      i_wb_cyc = $urandom % 2; i_wb_stb = $urandom % 2; i_wb_we = $urandom % 2;
      low3 = $urandom % 8;
      hb = ($urandom % 2) == 0;
      if ($urandom % 3 == 0) rd = $urandom;
      else rd = {hb, 28'd0, low3};
      if (rd[BW-1] && (rd[TW-1:0] == 0)) rd[0] = 1'b1;
      i_wb_data = rd;
      if ((i_wb_cyc & i_wb_stb & i_wb_we) == 0 || ($urandom % 3) != 0) begin
        if ($urandom % 4 != 0) i_wb_cyc = 0;
      end
      @(negedge i_clk); #1;
    end
    i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0; i_rst = 0; i_ce = 1;
    idle(3);
    wr(32'd3); idle(8);
    if (ints == 0) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] no interrupt ever observed");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

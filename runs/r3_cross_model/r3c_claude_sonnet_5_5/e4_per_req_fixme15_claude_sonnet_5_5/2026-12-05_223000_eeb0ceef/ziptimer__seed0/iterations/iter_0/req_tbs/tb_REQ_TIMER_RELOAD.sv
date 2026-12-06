module tb_REQ_TIMER_RELOAD;
  localparam BW = 32;
  reg clk = 0, rst = 1, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] wdata = 0;
  wire ack, stall, oint;
  wire [BW-1:0] rdata;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(wdata),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(rdata), .o_int(oint));

  always #5 clk = ~clk;

  task automatic wr(input [BW-1:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; wdata = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
    end
  endtask

  integer i, cnt, last, first_gap, gap, n;
  reg [30:0] val;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // reload_on_zero
    n = 5;
    wr(32'h80000000 | n);
    cnt = 0; last = -1; first_gap = -1;
    for (i = 0; i < 80; i = i + 1) begin
      @(negedge clk);
      val = rdata[30:0];
      if (val > n)
        $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value exceeded reload value");
      if (oint) begin
        cnt = cnt + 1;
        if (last >= 0) begin
          gap = i - last;
          if (gap < 2)
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] interrupt gap too small");
          if (first_gap < 0) first_gap = gap;
          else if (gap != first_gap)
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] inconsistent reload period");
        end
        last = i;
      end
    end
    if (cnt < 3)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no periodic interrupts with auto-reload");
    if (rdata[31] !== 1'b1)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] auto-reload bit not set");

    // no_reload_without_auto
    wr(32'd5);
    cnt = 0;
    for (i = 0; i < 60; i = i + 1) begin
      @(negedge clk);
      if (oint) cnt = cnt + 1;
    end
    if (cnt == 0)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no interrupt in one-shot mode");
    if (cnt > 1)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] one-shot reloaded/interrupted repeatedly");
    if (rdata[30:0] !== 31'd0)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value not zero after one-shot");
    if (rdata[31] !== 1'b0)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] auto-reload bit unexpectedly set");

    $display("PASS: [REQ_TIMER_RELOAD]");
    $finish;
  end
endmodule

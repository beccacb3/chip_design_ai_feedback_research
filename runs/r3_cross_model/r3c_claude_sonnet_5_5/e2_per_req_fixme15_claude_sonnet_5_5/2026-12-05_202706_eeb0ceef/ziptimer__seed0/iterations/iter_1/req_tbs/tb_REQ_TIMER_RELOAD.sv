module tb_REQ_TIMER_RELOAD;
  localparam BW = 32;
  reg clk = 0, rst = 1, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] din = 0;
  wire ack, stall, o_int;
  wire [BW-1:0] dout;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(o_int));

  always #5 clk = ~clk;

  integer cnt, i, last, gap, firstgap;
  reg [BW-1:0] v1;

  task wr(input [BW-1:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    ce = 1;
    @(negedge clk);

    // reload_on_zero
    wr((32'h1 << (BW-1)) | 32'd5);
    cnt = 0; last = -1; firstgap = -1;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (o_int) begin
        cnt = cnt + 1;
        if (last >= 0) begin
          gap = i - last;
          if (firstgap < 0) firstgap = gap;
          else if (gap != firstgap)
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] uneven reload period");
        end
        last = i;
      end
    end
    if (cnt < 4)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] timer did not reload periodically, ints=%0d", cnt);
    if (firstgap < 2)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] reload period too short");

    // no_reload_without_auto
    wr(32'd5);
    cnt = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (o_int) cnt = cnt + 1;
    end
    if (cnt != 1)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] expected exactly 1 int without auto-reload, got %0d", cnt);
    if (dout[BW-2:0] !== 0)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value not zero after one-shot");
    v1 = dout;
    repeat (10) begin
      @(negedge clk);
      if (o_int) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] unexpected int after one-shot");
      if (dout !== v1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value changed after one-shot");
    end

    $display("PASS: [REQ_TIMER_RELOAD]");
    $finish;
  end
endmodule

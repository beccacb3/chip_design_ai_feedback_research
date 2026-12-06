module tb_REQ_TIMER_RELOAD;
  localparam BW = 32;
  reg clk = 0, rst = 1, ce = 1, cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] din = 0;
  wire ack, stall, intr;
  wire [BW-1:0] dout;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task automatic wr(input [BW-1:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  integer cycles, count, last, i;
  integer gaps [0:7];
  integer ng;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);

    // Scenario: reload_on_zero
    wr(32'h8000_0000 | 32'd10);
    count = 0; last = 0; ng = 0;
    for (i = 1; i <= 120; i = i + 1) begin
      @(negedge clk);
      if (intr) begin
        if (count > 0 && ng < 8) begin gaps[ng] = i - last; ng = ng + 1; end
        last = i; count = count + 1;
      end
    end
    if (count < 3) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] too few interrupts with auto-reload: %0d", count);
    for (i = 1; i < ng; i = i + 1)
      if (gaps[i] != gaps[0])
        $fatal(1, "FAIL: [REQ_TIMER_RELOAD] inconsistent reload period");
    if (gaps[0] < 8 || gaps[0] > 13)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] reload period %0d not near 10", gaps[0]);

    // Scenario: no_reload_without_auto
    wr(32'd10);
    count = 0;
    for (i = 1; i <= 120; i = i + 1) begin
      @(negedge clk);
      if (intr) count = count + 1;
    end
    if (count < 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no interrupt in one-shot mode");
    if (count > 2) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] repeated interrupts without auto-reload: %0d", count);
    if (intr) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] interrupt still asserted without reload");
    if (dout[30:0] == 31'd10 || dout[30:0] > 31'd10)
      $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value reloaded without auto-reload: %0d", dout);

    $display("PASS: [REQ_TIMER_RELOAD]");
    $finish;
  end
endmodule

module tb_REQ_TIMER_COUNTDOWN;
  reg clk = 0, rst = 1, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, o_int;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce), .i_wb_cyc(cyc),
    .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(o_int));
  always #5 clk = ~clk;

  reg [30:0] exp;
  integer i;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
    end
  endtask

  task chk(input [30:0] e, input [255:0] msg);
    begin
      if (dout[30:0] !== e)
        $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %0s: got %0d exp %0d", msg, dout[30:0], e);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    ce = 1;
    // active countdown
    wr(32'd10);
    // after write cycle edge, value is 10 or 9 depending on ce at the write edge
    // ce was 1 during the write edge: write has priority, so value is 10
    chk(31'd10, "after write");
    exp = 10;
    for (i = 0; i < 9; i = i + 1) begin
      @(negedge clk);
      exp = exp - 1;
      chk(exp, "countdown_active");
    end
    // exp = 1 now; o_int not yet
    // paused: stop ce at value 1
    ce = 0;
    repeat (5) begin
      @(negedge clk);
      chk(31'd1, "countdown_paused");
    end
    // restart with a larger value and pause midway
    ce = 1;
    wr(32'd20);
    chk(31'd20, "after write2");
    exp = 20;
    repeat (3) begin
      @(negedge clk); exp = exp - 1; chk(exp, "active2");
    end
    ce = 0;
    repeat (4) begin
      @(negedge clk); chk(exp, "paused2");
    end
    ce = 1;
    repeat (3) begin
      @(negedge clk); exp = exp - 1; chk(exp, "resume");
    end
    // run to zero
    while (exp > 0) begin
      @(negedge clk); exp = exp - 1; chk(exp, "to zero");
    end
    // suspended on interrupt
    if (o_int !== 1'b1)
      $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] int not asserted at zero");
    repeat (1) begin
      @(negedge clk);
      chk(31'd0, "suspended_on_int");
    end
    // with int now cleared (no reload) value stays 0 as timer stopped
    repeat (4) begin
      @(negedge clk);
      chk(31'd0, "stays zero");
    end
    $display("PASS: [REQ_TIMER_COUNTDOWN]");
    $finish;
  end
endmodule

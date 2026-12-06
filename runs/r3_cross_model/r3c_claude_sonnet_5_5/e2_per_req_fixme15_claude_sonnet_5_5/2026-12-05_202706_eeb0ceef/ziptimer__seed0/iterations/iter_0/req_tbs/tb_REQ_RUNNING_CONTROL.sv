module tb_REQ_RUNNING_CONTROL;
  reg clk = 0, rst = 0, ce = 1, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));
  always #5 clk = ~clk;

  integer i, seen;
  reg [31:0] v1, v2;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
    end
  endtask

  task do_reset;
    begin
      @(negedge clk); rst = 1;
      @(negedge clk); @(negedge clk);
      rst = 0;
    end
  endtask

  initial begin
    do_reset;
    repeat (3) @(negedge clk);

    // start_with_nonzero
    wr(32'd6);
    v1 = dout;
    if (v1 == 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] value zero after nonzero write");
    seen = 0;
    for (i = 0; i < 30; i = i + 1) begin
      @(negedge clk);
      if (intr) seen = seen + 1;
    end
    if (seen == 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] no interrupt after nonzero start");

    // stop_on_zero_no_reload
    seen = 0;
    for (i = 0; i < 100; i = i + 1) begin
      @(negedge clk);
      if (intr) seen = seen + 1;
    end
    if (seen != 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] timer kept running after zero without reload");
    if (dout != 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] value not zero after stop");

    // start_with_zero
    do_reset;
    wr(32'd0);
    seen = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (intr) seen = seen + 1;
    end
    if (seen != 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] interrupt after zero write");
    if (dout != 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] value nonzero after zero write");

    // reset_asserted
    wr(32'd1000);
    repeat (5) @(negedge clk);
    v1 = dout;
    @(negedge clk);
    v2 = dout;
    if (v2 >= v1) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] timer not counting before reset");
    do_reset;
    if (intr) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] int set after reset");
    repeat (2) @(negedge clk);
    v1 = dout;
    repeat (5) @(negedge clk);
    v2 = dout;
    if (v1 != v2) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] timer still running after reset");
    if (intr) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] int after reset period");

    $display("PASS: [REQ_RUNNING_CONTROL]");
    $finish;
  end
endmodule

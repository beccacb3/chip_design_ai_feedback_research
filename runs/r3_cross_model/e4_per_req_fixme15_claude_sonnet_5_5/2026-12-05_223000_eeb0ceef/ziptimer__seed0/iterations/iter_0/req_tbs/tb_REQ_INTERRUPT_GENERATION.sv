module tb_REQ_INTERRUPT_GENERATION;
  reg clk = 0, rst = 0, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, oint;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(oint));
  always #5 clk = ~clk;

  task automatic fail(input [255*8:1] m);
    $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %0s", m);
  endtask

  task automatic wr(input [31:0] v);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = v;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  task automatic wait_int(input integer n, output reg got);
    integer i;
    begin
      got = 0;
      for (i = 0; i < n && !got; i = i + 1) begin
        @(negedge clk);
        if (oint === 1'b1) got = 1;
      end
    end
  endtask

  reg got;
  integer k;
  initial begin
    // reset
    rst = 1; ce = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    if (oint !== 1'b0) fail("int not clear after reset");

    // asserted
    ce = 1;
    wr(32'd5);
    wait_int(12, got);
    if (!got) fail("interrupt not asserted at terminal count");

    // cleared by no ce
    ce = 0;
    @(negedge clk);
    @(negedge clk);
    if (oint !== 1'b0) fail("interrupt not cleared when ce low");

    // asserted again, cleared by reset
    ce = 1;
    wr(32'd3);
    wait_int(10, got);
    if (!got) fail("interrupt not asserted (second)");
    rst = 1;
    @(negedge clk);
    @(negedge clk);
    if (oint !== 1'b0) fail("interrupt not cleared by reset");
    rst = 0;
    ce = 1;
    repeat (20) begin
      @(negedge clk);
      if (oint !== 1'b0) fail("interrupt after reset while not running");
    end

    // no interrupt without ce
    ce = 0;
    wr(32'd3);
    for (k = 0; k < 15; k = k + 1) begin
      @(negedge clk);
      if (oint !== 1'b0) fail("interrupt asserted with ce low");
    end

    // no early interrupt with large value
    ce = 1;
    wr(32'd100);
    for (k = 0; k < 50; k = k + 1) begin
      @(negedge clk);
      if (oint !== 1'b0) fail("early interrupt");
    end
    wait_int(80, got);
    if (!got) fail("interrupt not asserted for large count");

    // ce toggled low then clears
    ce = 0;
    @(negedge clk);
    @(negedge clk);
    if (oint !== 1'b0) fail("interrupt not cleared by ce low (large)");

    $display("PASS: [REQ_INTERRUPT_GENERATION]");
    $finish;
  end
endmodule

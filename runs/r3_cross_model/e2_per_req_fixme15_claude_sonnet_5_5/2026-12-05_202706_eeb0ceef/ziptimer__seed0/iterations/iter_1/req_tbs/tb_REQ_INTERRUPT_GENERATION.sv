module tb_REQ_INTERRUPT_GENERATION;
  reg clk=0, rst=0, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, o_int;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(o_int));
  always #5 clk = ~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0; din=0;
    end
  endtask

  task wait_int(input integer maxc, output reg got);
    integer i;
    begin
      got=0;
      for (i=0;i<maxc && !got;i=i+1) begin
        @(negedge clk);
        if (o_int) got=1;
      end
    end
  endtask

  reg got;
  integer k;
  initial begin
    ce=0;
    rst=1;
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);
    // no spurious interrupt
    ce=1;
    repeat(5) begin
      @(negedge clk);
      if (o_int) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] spurious interrupt after reset");
    end
    // interrupt asserted
    wr(32'd4);
    wait_int(12, got);
    if (!got) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt not asserted at terminal count");
    // cleared by no ce
    ce=0;
    repeat(2) @(negedge clk);
    if (o_int) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared when ce low");
    // re-generate and clear by reset
    ce=1;
    wr(32'd3);
    wait_int(12, got);
    if (!got) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] second interrupt not asserted");
    rst=1;
    @(negedge clk);
    @(negedge clk);
    if (o_int) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared by reset");
    rst=0;
    for (k=0;k<5;k=k+1) begin
      @(negedge clk);
      if (o_int) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt reappeared after reset");
    end
    $display("PASS: [REQ_INTERRUPT_GENERATION]");
    $finish;
  end
endmodule

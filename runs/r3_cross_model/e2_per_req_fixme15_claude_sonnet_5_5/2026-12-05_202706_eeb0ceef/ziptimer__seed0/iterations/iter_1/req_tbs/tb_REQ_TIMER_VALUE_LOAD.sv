module tb_REQ_TIMER_VALUE_LOAD;
  reg clk=0, rst=0, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, intr;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(intr));
  always #5 clk=~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0;
      @(negedge clk);
    end
  endtask

  task chk(input [31:0] d);
    begin
      wr(d);
      if (dout[30:0] !== d[30:0])
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] value %h expected low bits of %h", dout, d);
      if (dout[31] !== d[31])
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] reload flag wrong for write %h", d);
      if (stall !== 1'b0)
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] stall asserted");
    end
  endtask

  integer i;
  reg [31:0] vals [0:7];
  initial begin
    vals[0]=32'h00000005; vals[1]=32'h12345678; vals[2]=32'h7FFFFFFF;
    vals[3]=32'h00000001; vals[4]=32'h80000010; vals[5]=32'hFFFFFFFF;
    vals[6]=32'h00000000; vals[7]=32'h80000000;
    rst=1; repeat(3) @(negedge clk); rst=0; @(negedge clk);
    // load_timer_value, with and without reload flag
    for (i=0;i<6;i=i+1) chk(vals[i]);
    // load_zero_value, with and without reload flag
    chk(vals[6]);
    chk(32'h0000ABCD);
    chk(vals[7]);
    chk(32'h0);
    // ack check
    @(negedge clk); cyc=1; stb=1; we=1; din=32'h42;
    @(posedge clk); #1;
    if (ack !== 1'b1)
      $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] no ack on write");
    @(negedge clk); cyc=0; stb=0; we=0;
    $display("PASS: [REQ_TIMER_VALUE_LOAD]");
    $finish;
  end
endmodule

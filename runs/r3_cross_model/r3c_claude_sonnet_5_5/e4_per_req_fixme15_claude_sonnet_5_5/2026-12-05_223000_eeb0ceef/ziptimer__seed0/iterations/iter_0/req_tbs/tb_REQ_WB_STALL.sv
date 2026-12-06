`timescale 1ns/1ps
module tb_REQ_WB_STALL;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 0, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data),
    .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  integer checks = 0;
  task chk(input [255:0] what);
    begin
      checks = checks + 1;
      if (o_wb_stall !== 1'b0)
        $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 during %0s (val=%b)", what, o_wb_stall);
    end
  endtask

  // continuous monitor
  always @(negedge i_clk) chk("monitor");

  task bus(input cyc, input stb, input we, input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = cyc; i_wb_stb = stb; i_wb_we = we; i_wb_data = d;
      chk("bus drive");
      @(posedge i_clk); #1;
      chk("after posedge");
    end
  endtask

  task idle;
    begin
      bus(0,0,0,0);
    end
  endtask

  integer i;
  initial begin
    // during reset
    @(negedge i_clk); i_rst = 1; chk("reset assert");
    repeat (3) begin @(posedge i_clk); #1; chk("in reset"); end
    // bus activity during reset
    bus(1,1,1,32'h10);
    bus(1,1,0,0);
    @(negedge i_clk); i_rst = 0;
    idle;
    i_ce = 1;
    // write non-reload
    bus(1,1,1,32'h00000005);
    idle;
    repeat (10) begin @(posedge i_clk); #1; chk("counting"); end
    // read
    bus(1,1,0,0);
    idle;
    // write reload
    bus(1,1,1,32'h80000003);
    idle;
    repeat (20) begin @(posedge i_clk); #1; chk("reload running"); end
    // ce off
    i_ce = 0;
    bus(1,1,0,0);
    repeat (3) begin @(posedge i_clk); #1; chk("ce off"); end
    i_ce = 1;
    // stb without cyc, cyc without stb
    bus(0,1,1,32'h7);
    bus(1,0,1,32'h7);
    bus(0,1,0,0);
    // random traffic
    for (i = 0; i < 300; i = i + 1) begin
      @(negedge i_clk);
      i_ce = $random; i_rst = ($random % 40) == 0;
      i_wb_cyc = $random; i_wb_stb = $random; i_wb_we = $random;
      i_wb_data = $random;
      chk("random");
      @(posedge i_clk); #1;
      chk("random post");
    end
    idle;
    if (checks < 100) $fatal(1, "FAIL: [REQ_WB_STALL] too few checks");
    $display("PASS: [REQ_WB_STALL]");
    $finish;
  end
endmodule

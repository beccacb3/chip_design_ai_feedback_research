`timescale 1ns/1ps
module tb_REQ_WB_STALL;
  reg clk = 0, rst = 0, ce = 0;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] wdata = 0;
  wire ack, stall, intr;
  wire [31:0] rdata;
  integer checks = 0;
  integer i;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(wdata),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(rdata), .o_int(intr));

  always #5 clk = ~clk;

  // Continuous monitor: sample just after each posedge and at each negedge
  always @(posedge clk) begin
    #1;
    checks = checks + 1;
    if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 after posedge (%b)", stall);
  end
  always @(negedge clk) begin
    checks = checks + 1;
    if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 at negedge (%b)", stall);
  end

  task bus(input c, input s, input w, input [31:0] d, input e);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; wdata = d; ce = e;
      #1;
      if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 during bus op");
      @(negedge clk);
      if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 after bus op");
    end
  endtask

  initial begin
    #1;
    if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 at time 0");
    // reset
    @(negedge clk); rst = 1;
    #1;
    if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 in reset");
    bus(0,0,0,0,0);
    bus(1,1,1,32'h8000_0000,1);
    @(negedge clk); rst = 0;
    bus(0,0,0,0,0);
    // idle
    bus(0,0,0,0,1);
    // write without reload
    bus(1,1,1,32'h0000_0005,1);
    bus(0,0,0,0,1);
    // read
    bus(1,1,0,0,1);
    // write with reload
    bus(1,1,1,32'h8000_0003,1);
    for (i = 0; i < 12; i = i + 1) bus(0,0,0,0,1);
    // read while running, ce low
    bus(1,1,0,0,0);
    bus(1,1,1,32'h0000_0002,0);
    // back-to-back mixed ops
    for (i = 0; i < 20; i = i + 1)
      bus(i[0], i[1] | i[0], i[2], i*32'h01010101, i[3]);
    // reset mid-run
    @(negedge clk); rst = 1;
    #1;
    if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 in mid reset");
    bus(1,1,1,32'h1,1);
    @(negedge clk); rst = 0;
    bus(1,1,0,0,1);
    bus(0,0,0,0,0);
    if (checks < 50) $fatal(1, "FAIL: [REQ_WB_STALL] too few checks");
    $display("PASS: [REQ_WB_STALL]");
    $finish;
  end
endmodule

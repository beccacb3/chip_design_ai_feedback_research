`timescale 1ns/1ps
module tb_REQ_WB_ACKNOWLEDGE;
  reg clk = 0, rst = 0, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] data = 0;
  wire ack, stall, o_int;
  wire [31:0] odata;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(data),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(odata), .o_int(o_int));

  always #5 clk = ~clk;

  // Apply inputs at negedge, check ack after next posedge
  task step(input c, input s, input w, input [31:0] d, input r);
    reg exp;
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; data = d; rst = r;
      exp = c && s;
      @(posedge clk);
      #1;
      if (ack !== exp)
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack=%b expected %b (cyc=%b stb=%b we=%b rst=%b)",
               ack, exp, c, s, w, r);
      if (stall !== 1'b0)
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] stall not 0");
    end
  endtask

  integer i;
  reg [3:0] rv;
  initial begin
    // initial idle cycles
    step(0,0,0,0,0);
    step(0,0,0,0,0);
    // ack_cycle_strobe: write
    step(1,1,1,32'h100,0);
    // ack drops when idle after strobe
    step(0,0,0,0,0);
    // read
    step(1,1,0,0,0);
    step(0,0,0,0,0);
    // no_ack_no_strobe
    step(1,0,0,0,0);
    step(1,0,1,32'h50,0);
    step(0,1,1,32'h50,0);
    step(0,1,0,0,0);
    step(0,0,1,0,0);
    // back-to-back strobes
    step(1,1,1,32'h200,0);
    step(1,1,0,0,0);
    step(1,1,1,32'h10,0);
    step(1,0,0,0,0);
    // with ce low
    ce = 0;
    step(1,1,0,0,0);
    step(1,0,0,0,0);
    step(1,1,1,32'h20,0);
    ce = 1;
    // with reset asserted
    step(1,1,0,0,1);
    step(1,0,0,0,1);
    step(0,0,0,0,0);
    // random sweep
    for (i = 0; i < 300; i = i + 1) begin
      rv = $random;
      step(rv[0], rv[1], rv[2], {1'b0, 15'd0, $random} & 32'h0000FFFF, (rv[3] && ($random & 3) == 0));
    end
    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    $finish;
  end
endmodule

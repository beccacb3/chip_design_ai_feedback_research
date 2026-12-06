`timescale 1ns/1ps
module tb_REQ_INTERRUPT_GENERATION;
  reg clk=0, rst=0, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, o_int;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(o_int));
  always #5 clk=~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0;
    end
  endtask

  // wait for interrupt, up to max clocks; returns count (-1 if none)
  task wait_int(input integer max, output integer n);
    integer i;
    begin
      n=-1;
      for (i=1;i<=max && n<0;i=i+1) begin
        @(negedge clk);
        if (o_int===1'b1) n=i;
      end
    end
  endtask

  integer n;
  initial begin
    rst=1; ce=0;
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);

    // interrupt_asserted
    ce=1;
    wr(32'h5);
    wait_int(10,n);
    if (n<0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt at terminal count");
    // pulse in one-shot mode
    @(negedge clk); @(negedge clk);
    if (o_int!==1'b0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared after pulse");

    // too-early check
    wr(32'h8);
    wait_int(10,n);
    if (n<0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt for 8");
    if (n<6) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt too early");

    // cleared by no ce
    wr(32'h4);
    wait_int(10,n);
    if (n<0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt before ce test");
    ce=0;
    @(negedge clk);
    if (o_int!==1'b0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared with ce low");
    repeat(5) begin
      @(negedge clk);
      if (o_int!==1'b0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt asserted with ce low");
    end

    // cleared by reset
    ce=1;
    wr(32'h4);
    wait_int(10,n);
    if (n<0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt before reset test");
    rst=1;
    @(negedge clk);
    if (o_int!==1'b0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared by reset");
    rst=0;
    repeat(5) begin
      @(negedge clk);
      if (o_int!==1'b0) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt after reset without start");
    end

    $display("PASS: [REQ_INTERRUPT_GENERATION]");
    $finish;
  end
endmodule

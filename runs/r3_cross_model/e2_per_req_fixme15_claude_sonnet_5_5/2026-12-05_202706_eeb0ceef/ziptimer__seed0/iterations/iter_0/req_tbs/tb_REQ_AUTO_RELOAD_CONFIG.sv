module tb_REQ_AUTO_RELOAD_CONFIG;
  reg clk=0, rst=1, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] wd=0;
  wire ack1, st1, int1, ack0, st0, int0;
  wire [31:0] rd1, rd0;
  ziptimer #(.BW(32),.RELOADABLE(1)) d1(clk,rst,ce,cyc,stb,we,wd,ack1,st1,rd1,int1);
  ziptimer #(.BW(32),.RELOADABLE(0)) d0(clk,rst,ce,cyc,stb,we,wd,ack0,st0,rd0,int0);
  always #5 clk=~clk;

  integer c1, c0;

  task wr(input [31:0] d);
    begin
      @(negedge clk); cyc=1; stb=1; we=1; wd=d;
      @(negedge clk); cyc=0; stb=0; we=0;
    end
  endtask

  task run(input [31:0] d, input integer exp1, input integer exp0, input bit atleast);
    integer i;
    begin
      ce=0;
      @(negedge clk); rst=1;
      @(negedge clk); rst=0;
      wr(d);
      // read-back MSB check
      @(negedge clk); cyc=1; stb=1; we=0;
      @(negedge clk); cyc=0; stb=0;
      if (rd0[31] !== 1'b0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 reload flag set");
      if (rd1[31] !== d[31]) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reload flag mismatch");
      c1=0; c0=0; ce=1;
      for (i=0;i<80;i=i+1) begin
        @(posedge clk); #1;
        if (int1===1'b1) c1=c1+1;
        if (int0===1'b1) c0=c0+1;
      end
      ce=0;
      if (atleast) begin
        if (c1 < exp1) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reload enabled: too few interrupts");
      end else begin
        if (c1 != exp1) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] interrupt count mismatch with reload clear");
      end
      if (c0 != exp0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 must not reload");
    end
  endtask

  initial begin
    // reload_enabled_write
    run(32'h80000004, 3, 1, 1);
    // reload_disabled_write (MSB clear)
    run(32'h00000004, 1, 1, 0);
    // flag updated on every write: set then clear
    run(32'h80000003, 3, 1, 1);
    run(32'h00000005, 1, 1, 0);
    $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
    $finish;
  end
endmodule

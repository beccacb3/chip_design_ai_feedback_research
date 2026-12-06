module tb_REQ_AUTO_RELOAD_CONFIG;
  reg clk=0, rst=1, ce=1, cyc=0, stb=0, we=0;
  reg [31:0] d=0;
  wire ack0, st0, int0, ack1, st1, int1;
  wire [31:0] o0, o1;
  integer cnt0, cnt1, i;
  reg c_en;
  ziptimer #(.BW(32), .RELOADABLE(1)) d0(clk,rst,ce,cyc,stb,we,d,ack0,st0,o0,int0);
  ziptimer #(.BW(32), .RELOADABLE(0)) d1(clk,rst,ce,cyc,stb,we,d,ack1,st1,o1,int1);
  always #5 clk=~clk;
  always @(posedge clk) begin
    if (c_en) begin
      if (int0===1'b1) cnt0 = cnt0+1;
      if (int1===1'b1) cnt1 = cnt1+1;
    end
  end

  task wr(input [31:0] v);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; d=v;
      @(negedge clk);
      cyc=0; stb=0; we=0;
    end
  endtask

  task run(input integer n);
    begin
      cnt0=0; cnt1=0; c_en=1;
      repeat(n) @(negedge clk);
      c_en=0;
    end
  endtask

  initial begin
    c_en=0; cnt0=0; cnt1=0;
    repeat(3) @(negedge clk);
    rst=0;
    // reload enabled write
    wr(32'h80000003);
    #1;
    if (o0[31]!==1'b1) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not set on reloadable");
    if (o1[31]!==1'b0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] flag set when RELOADABLE=0");
    run(40);
    if (cnt0 < 5) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reloadable timer did not repeat");
    if (cnt1 > 2) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] non-reloadable timer repeated");
    // write with MSB=0 clears flag: one-shot
    wr(32'h00000003);
    #1;
    if (o0[31]!==1'b0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared by write");
    run(5); // let any interrupt settle
    run(40);
    if (cnt0 > 0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] one-shot kept interrupting");
    // re-enable with different value
    wr(32'h80000005);
    run(60);
    if (cnt0 < 5) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reload with new value failed");
    // reload disabled instance: one-shot over long window
    wr(32'h80000004);
    #1;
    if (o1[31]!==1'b0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] disabled flag nonzero");
    run(5);
    run(40);
    if (cnt1 > 0) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] disabled reload repeated");
    $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
    $finish;
  end
endmodule

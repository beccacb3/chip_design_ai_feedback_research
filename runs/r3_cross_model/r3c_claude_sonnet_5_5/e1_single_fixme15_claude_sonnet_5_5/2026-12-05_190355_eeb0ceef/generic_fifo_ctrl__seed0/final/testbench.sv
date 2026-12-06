`timescale 1ns/1ps
module tb;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer wcnt=0, rcnt=0, i, seen_af=0, seen_ae=0, lvl;
  reg [3:0] exp_w, exp_r;

  // Reference model: count only operations accepted at the sampling edge
  always @(posedge wclk) if (wrst_n && wen && !wfull) wcnt = wcnt + 1;
  always @(posedge rclk) if (rrst_n && ren && !rempty) rcnt = rcnt + 1;

  task chk(input c, input [255:0] m);
    if(!c) $fatal(1,"FAIL: %0s", m);
  endtask

  task wr1;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
    end
  endtask
  task rd1;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
    end
  endtask
  task settle; repeat(8) @(posedge rclk); repeat(8) @(posedge wclk); @(negedge wclk); endtask

  initial begin
    #23; wrst_n=1; rrst_n=1;
    repeat(3) @(negedge wclk);
    chk(rempty===1,"rempty after reset");
    chk(wfull===0,"wfull after reset");
    chk(mem_waddr===0,"waddr reset");
    chk(mem_raddr===0,"raddr reset");
    chk(mem_wen===0 && mem_ren===0,"enables idle");
    // fill
    for(i=0;i<8;i=i+1) begin
      wr1;
      repeat(2) @(negedge wclk);
      if(walmost_full===1) seen_af=1;
      chk(wcnt==i+1,"model write count");
      chk(mem_waddr===wcnt[3:0],"waddr increments");
    end
    chk(wfull===1,"wfull when 8 written");
    chk(seen_af,"walmost_full seen");
    wr1;
    chk(wcnt==8,"model ignores write when full");
    chk(mem_waddr===4'd8,"no write when full");
    settle;
    chk(rempty===0,"not empty after writes");
    // drain
    for(i=0;i<8;i=i+1) begin
      rd1;
      @(negedge rclk);
      if(ralmost_empty===1) seen_ae=1;
      chk(rcnt==i+1,"model read count");
      chk(mem_raddr===rcnt[3:0],"raddr increments");
    end
    chk(rempty===1,"rempty after drain");
    chk(seen_ae,"ralmost_empty seen");
    rd1;
    chk(rcnt==8,"model ignores read when empty");
    chk(mem_raddr===4'd8,"no read when empty");
    settle;
    chk(wfull===0,"wfull cleared after reads");
    // single write/read
    wr1; settle;
    chk(rempty===0,"rempty deasserts");
    rd1; settle;
    chk(rempty===1,"empty again");
    chk(mem_raddr===mem_waddr,"pointers equal when empty");
    // random phase: ungated enables, model counts accepted ops
    for(i=0;i<300;i=i+1) begin
      @(negedge wclk);
      wen=($random%2!=0);
      @(negedge rclk);
      ren=($random%2!=0);
    end
    @(negedge wclk); wen=0; @(negedge rclk); ren=0;
    settle;
    exp_w=wcnt[3:0]; exp_r=rcnt[3:0];
    chk(mem_waddr===exp_w,"final waddr");
    chk(mem_raddr===exp_r,"final raddr");
    lvl=wcnt-rcnt;
    chk(lvl>=0 && lvl<=8,"level range");
    chk(wfull===(lvl==8),"final wfull");
    chk(rempty===(lvl==0),"final rempty");
    // async reset
    wrst_n=0; rrst_n=0; #20;
    chk(mem_waddr===0 && mem_raddr===0,"async reset pointers");
    chk(rempty===1 && wfull===0,"async reset flags");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

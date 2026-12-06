`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1;
  reg signed [15:-16] x0=0,y0=0,x1=0,y1=0;
  reg draw=0, rd=1;
  wire busy, xm, valid;
  wire signed [15:0] maj, mnr;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mnr),.valid_o(valid));
  always #5 clk=~clk;

  integer cnt, t, drain, w;
  integer pm [0:1023];
  integer pn [0:1023];
  reg xmaj_seen;
  reg sawbusy;

  task do_reset;
    begin
      @(negedge clk);
      rst=1; draw=0;
      repeat(3) @(negedge clk);
      rst=0;
      repeat(2) @(negedge clk);
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer dx, dy, adx, ady, dm, s, d, e, ms, me, mi, ma, k;
    begin
      dx=bx-ax; dy=by-ay;
      adx=dx<0?-dx:dx; ady=dy<0?-dy:dy;
      dm=adx>ady?adx:ady;
      // ensure idle before start
      w=0;
      while (busy!==1'b0 && w<2000) begin @(negedge clk); w=w+1; end
      if (busy!==1'b0) $fatal(1,"FAIL: busy stuck high before line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      repeat(4) @(negedge clk);
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16;
      rd=1; draw=1;
      sawbusy=0; w=0;
      while (!sawbusy && w<20) begin
        @(negedge clk);
        if (busy===1'b1) sawbusy=1;
        w=w+1;
      end
      draw=0;
      if (!sawbusy) $fatal(1,"FAIL: busy never asserted line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      cnt=0; t=0; drain=0; xmaj_seen=1'bx;
      // collect pixels at negedge (stable, away from posedge)
      while (t<5000 && drain<4) begin
        if (valid===1'b1 && cnt<1024) begin
          pm[cnt]=maj; pn[cnt]=mnr; xmaj_seen=xm; cnt=cnt+1;
        end
        if (busy===1'b0) drain=drain+1;
        @(negedge clk);
        t=t+1;
      end
      if (t>=5000) $fatal(1,"FAIL: timeout line %0d,%0d->%0d,%0d busy=%b valid=%b cnt=%0d",ax,ay,bx,by,busy,valid,cnt);
      if (cnt!=dm+1) $fatal(1,"FAIL: pixel count %0d expected %0d line %0d,%0d->%0d,%0d",cnt,dm+1,ax,ay,bx,by);
      if (xmaj_seen !== (adx>ady)) $fatal(1,"FAIL: x_major wrong line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      if (adx>ady) begin ms=ax; me=bx; mi=ay; ma=by; end
      else begin ms=ay; me=by; mi=ax; ma=bx; end
      if (!((pm[0]==ms && pn[0]==mi && pm[cnt-1]==me && pn[cnt-1]==ma) ||
            (pm[0]==me && pn[0]==ma && pm[cnt-1]==ms && pn[cnt-1]==mi)))
        $fatal(1,"FAIL: endpoints wrong line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      for (k=1;k<cnt;k=k+1) begin
        d=pm[k]-pm[k-1];
        if (d!=1 && d!=-1) $fatal(1,"FAIL: major step %0d",d);
        s=pn[k]-pn[k-1];
        if (s>1 || s<-1) $fatal(1,"FAIL: minor step %0d",s);
      end
      for (k=0;k<cnt;k=k+1) begin
        if (adx>ady) begin
          e=(pn[k]-ay)*dx-(pm[k]-ax)*dy;
          if (dx!=0) begin
            if (e<0) e=-e;
            if (e>adx) $fatal(1,"FAIL: deviation too large");
          end
        end else begin
          e=(pn[k]-ax)*dy-(pm[k]-ay)*dx;
          if (dy!=0) begin
            if (e<0) e=-e;
            if (e>ady) $fatal(1,"FAIL: deviation too large");
          end
        end
      end
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    repeat(2) @(negedge clk);
    if (busy!==1'b0) $fatal(1,"FAIL: busy after reset");
    if (valid!==1'b0) $fatal(1,"FAIL: valid after reset");
    run(0,0,10,3);
    do_reset;
    run(0,0,3,10);
    do_reset;
    run(10,3,0,0);
    do_reset;
    run(2,12,12,2);
    do_reset;
    run(0,0,20,0);
    do_reset;
    run(5,1,5,15);
    do_reset;
    run(1,1,9,6);
    do_reset;
    run(20,5,4,9);
    do_reset;
    run(0,0,1,0);
    // back-to-back without reset
    run(3,3,12,8);
    run(8,2,2,9);
    // reset mid-draw
    @(negedge clk);
    x0=0; y0=0; x1=200<<<16; y1=50<<<16; draw=1; rd=1;
    @(negedge clk); @(negedge clk); draw=0;
    repeat(5) @(negedge clk);
    rst=1;
    repeat(3) @(negedge clk);
    rst=0;
    repeat(2) @(negedge clk);
    if (busy!==1'b0) $fatal(1,"FAIL: busy after mid reset");
    if (valid!==1'b0) $fatal(1,"FAIL: valid after mid reset");
    run(0,0,8,4);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

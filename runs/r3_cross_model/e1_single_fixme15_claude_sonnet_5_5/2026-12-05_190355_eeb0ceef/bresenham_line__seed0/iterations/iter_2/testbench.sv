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
  integer pm [0:2047];
  integer pn [0:2047];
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

  // sample one cycle (at negedge); consecutive identical pixels are merged
  task sample;
    begin
      if (valid===1'b1) begin
        if (cnt==0 || pm[cnt-1]!=maj || pn[cnt-1]!=mnr) begin
          if (cnt<2048) begin pm[cnt]=maj; pn[cnt]=mnr; cnt=cnt+1; end
        end
        xmaj_seen=xm;
      end
    end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer dx, dy, adx, ady, dm, dn, s, d, e, ms, me, mi, ma, k, lim;
    integer dirm, dirn, mn, mx, j;
    reg found;
    begin
      dx=bx-ax; dy=by-ay;
      adx=dx<0?-dx:dx; ady=dy<0?-dy:dy;
      dm=adx>ady?adx:ady;
      dn=adx>ady?ady:adx;
      w=0;
      while (busy!==1'b0 && w<3000) begin @(negedge clk); w=w+1; end
      if (busy!==1'b0) $fatal(1,"FAIL: busy stuck high before line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      repeat(4) @(negedge clk);
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16;
      rd=1; draw=1;
      cnt=0; t=0; drain=0; xmaj_seen=1'bx; sawbusy=0;
      // collect from the draw request onward
      while (t<6000 && (!sawbusy || drain<4)) begin
        @(negedge clk);
        t=t+1;
        if (t==2) draw=0;
        if (busy===1'b1) begin sawbusy=1; drain=0; end
        else if (sawbusy) drain=drain+1;
        else if (t>20) $fatal(1,"FAIL: busy never asserted line %0d,%0d->%0d,%0d",ax,ay,bx,by);
        sample;
      end
      draw=0;
      if (t>=6000) $fatal(1,"FAIL: timeout line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      if (cnt<dm+1) $fatal(1,"FAIL: too few pixels %0d (min %0d) line %0d,%0d->%0d,%0d",cnt,dm+1,ax,ay,bx,by);
      if (cnt>dm+1+dn) $fatal(1,"FAIL: too many pixels %0d (max %0d) line %0d,%0d->%0d,%0d",cnt,dm+1+dn,ax,ay,bx,by);
      if (adx!=ady && xmaj_seen !== (adx>ady)) $fatal(1,"FAIL: x_major wrong line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      if (adx>=ady && adx!=0 && adx==ady) begin end
      if (adx>ady || (adx==ady && xmaj_seen===1'b1)) begin ms=ax; me=bx; mi=ay; ma=by; end
      else begin ms=ay; me=by; mi=ax; ma=bx; end
      if (!((pm[0]==ms && pn[0]==mi && pm[cnt-1]==me && pn[cnt-1]==ma) ||
            (pm[0]==me && pn[0]==ma && pm[cnt-1]==ms && pn[cnt-1]==mi)))
        $fatal(1,"FAIL: endpoints wrong line %0d,%0d->%0d,%0d",ax,ay,bx,by);
      // step and monotonicity checks
      dirm=0; dirn=0;
      for (k=1;k<cnt;k=k+1) begin
        d=pm[k]-pm[k-1];
        s=pn[k]-pn[k-1];
        if (d>1 || d<-1) $fatal(1,"FAIL: major step %0d line %0d,%0d->%0d,%0d",d,ax,ay,bx,by);
        if (s>1 || s<-1) $fatal(1,"FAIL: minor step %0d line %0d,%0d->%0d,%0d",s,ax,ay,bx,by);
        if (d!=0) begin
          if (dirm==0) dirm=d;
          else if (dirm!=d) $fatal(1,"FAIL: major not monotonic line %0d,%0d->%0d,%0d",ax,ay,bx,by);
        end
        if (s!=0) begin
          if (dirn==0) dirn=s;
          else if (dirn!=s) $fatal(1,"FAIL: minor not monotonic line %0d,%0d->%0d,%0d",ax,ay,bx,by);
        end
      end
      // every major value between endpoints must appear
      mn = ms<me?ms:me; mx = ms<me?me:ms;
      for (j=mn;j<=mx;j=j+1) begin
        found=0;
        for (k=0;k<cnt;k=k+1) if (pm[k]==j) found=1;
        if (!found) $fatal(1,"FAIL: major %0d missing line %0d,%0d->%0d,%0d",j,ax,ay,bx,by);
      end
      // deviation from ideal line
      for (k=0;k<cnt;k=k+1) begin
        if (adx>=ady && xmaj_seen===1'b1) begin
          e=(pn[k]-ay)*dx-(pm[k]-ax)*dy;
        end else begin
          e=(pn[k]-ax)*dy-(pm[k]-ay)*dx;
        end
        if (e<0) e=-e;
        lim=adx+ady;
        if (e>lim) $fatal(1,"FAIL: deviation too large line %0d,%0d->%0d,%0d",ax,ay,bx,by);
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

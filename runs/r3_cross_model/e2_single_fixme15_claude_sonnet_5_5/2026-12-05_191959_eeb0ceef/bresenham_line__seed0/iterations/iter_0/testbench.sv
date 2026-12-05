`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1;
  reg signed [15:-16] x0=0,y0=0,x1=0,y1=0;
  reg draw=0, rd=0;
  wire busy, valid, xmaj;
  wire signed [15:0] maj, mnr;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xmaj),.major_o(maj),.minor_o(mnr),.valid_o(valid));
  always #5 clk=~clk;

  integer em[0:255]; integer en[0:255]; integer ecnt;
  integer gm[0:1023]; integer gn[0:1023]; integer gcnt;

  task model(input integer ax,input integer ay,input integer bx,input integer by,output reg xm);
    integer dx,dy,adx,ady,lm,ln,gl,dmaj,dmin,eps,m,n,sl,lx,ly,rx,ry;
    begin
      dx=bx-ax; dy=by-ay; adx=dx<0?-dx:dx; ady=dy<0?-dy:dy;
      xm=(adx>ady);
      if(xm) begin
        if(ax<=bx) begin lx=ax;ly=ay;rx=bx;ry=by; end else begin lx=bx;ly=by;rx=ax;ry=ay; end
        m=lx; n=ly; gl=rx; dmaj=adx; dmin=ady; sl=(ry>=ly)?1:-1;
      end else begin
        if(ay<=by) begin lx=ax;ly=ay;rx=bx;ry=by; end else begin lx=bx;ly=by;rx=ax;ry=ay; end
        m=ly; n=lx; gl=ry; dmaj=ady; dmin=adx; sl=(rx>=lx)?1:-1;
      end
      eps=0; ecnt=0;
      em[0]=m; en[0]=n; ecnt=1;
      while(m<gl) begin
        m=m+1;
        if(2*eps+dmin>=dmaj) begin n=n+sl; eps=eps+dmin-dmaj; end
        else eps=eps+dmin;
        em[ecnt]=m; en[ecnt]=n; ecnt=ecnt+1;
      end
    end
  endtask

  task run(input integer ax,input integer ay,input integer bx,input integer by);
    reg xm; integer t,i; reg sawbusy;
    begin
      model(ax,ay,bx,by,xm);
      @(negedge clk);
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16;
      draw=1; rd=1; gcnt=0; sawbusy=0;
      @(negedge clk); draw=0;
      t=0;
      while(t<2000 && !(sawbusy && !busy)) begin
        if(busy) begin
          sawbusy=1;
          if(xmaj!==xm) $fatal(1,"FAIL: [REQ_LINE_PREP] x_major_o wrong for %0d,%0d->%0d,%0d",ax,ay,bx,by);
        end
        if(valid===1'b1 && gcnt<1024) begin gm[gcnt]=maj; gn[gcnt]=mnr; gcnt=gcnt+1; end
        @(negedge clk); t=t+1;
      end
      if(!sawbusy) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o never asserted");
      if(busy) $fatal(1,"FAIL: [REQ_RASTER_DONE] busy_o never deasserted");
      if(valid!==1'b0) $fatal(1,"FAIL: [REQ_RASTER_DONE] valid_o not cleared at end");
      if(gcnt<ecnt) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] too few pixels %0d<%0d",gcnt,ecnt);
      for(i=0;i<ecnt;i=i+1)
        if(gm[i]!==em[i] || gn[i]!==en[i])
          $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel %0d got %0d,%0d exp %0d,%0d (line %0d,%0d->%0d,%0d)",i,gm[i],gn[i],em[i],en[i],ax,ay,bx,by);
      if(gcnt!=ecnt) $fatal(1,"FAIL: [REQ_RASTER_DONE] pixel count %0d exp %0d",gcnt,ecnt);
      repeat(3) @(negedge clk);
    end
  endtask

  integer k;
  initial begin
    repeat(3) @(negedge clk);
    if(busy!==0||valid!==0||xmaj!==0) $fatal(1,"FAIL: [REQ_RESET] outputs not cleared");
    rst=0;
    repeat(3) @(negedge clk);
    if(busy!==0) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy while idle");
    run(10,10,20,14);   // x major pos
    run(20,14,10,10);   // x reversed
    run(10,10,14,20);   // y major pos
    run(14,20,10,10);   // y reversed
    run(10,20,20,14);   // x major neg
    run(10,20,14,10);   // y major neg
    run(14,10,10,20);
    run(10,10,20,10);   // horizontal
    run(10,10,10,20);   // vertical
    run(10,10,10,10);   // single point
    run(10,10,20,20);   // equal deltas
    run(20,20,10,10);
    run(10,20,20,10);
    run(5,5,40,17);
    run(5,5,17,40);
    // reset mid-line
    @(negedge clk);
    x0=10<<<16;y0=10<<<16;x1=60<<<16;y1=30<<<16; draw=1; rd=1;
    @(negedge clk); draw=0;
    repeat(5) @(negedge clk);
    rst=1; @(negedge clk); @(negedge clk);
    if(busy!==0||valid!==0||xmaj!==0) $fatal(1,"FAIL: [REQ_RESET] mid-line reset not cleared");
    rst=0; repeat(3) @(negedge clk);
    run(3,4,12,9);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

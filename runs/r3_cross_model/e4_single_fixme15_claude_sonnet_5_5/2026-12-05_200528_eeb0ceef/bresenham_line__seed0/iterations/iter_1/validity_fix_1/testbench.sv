`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, draw=0, rd=1;
  reg signed [31:0] x0=0,y0=0,x1=0,y1=0;
  wire busy, xm, valid;
  wire signed [15:0] maj, min;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(min),.valid_o(valid));
  always #5 clk=~clk;

  integer em[0:1023], en[0:1023], ecnt;
  integer gm[0:1023], gn[0:1023], gcnt;
  reg collecting;
  reg mslope; // model: minor slope positive

  always @(negedge clk) if (collecting && valid) begin
    if (!(gcnt>0 && gm[gcnt-1]==maj && gn[gcnt-1]==min)) begin
      if (gcnt<1024) begin gm[gcnt]=maj; gn[gcnt]=min; end
      gcnt=gcnt+1;
    end
  end

  // Reference model: t=eps+dmin; step minor if 2*t>=dmaj
  task model(input integer ax,input integer ay,input integer bx,input integer by);
    integer lx,ly,rx,ry,dx,dy,dmaj,dmin,eps,m,n,goal,sl,xmj,t;
    begin
      dx=(ax>bx)?ax-bx:bx-ax; dy=(ay>by)?ay-by:by-ay;
      xmj=(dx>dy);
      if (xmj) begin
        if (ax<=bx) begin lx=ax;ly=ay;rx=bx;ry=by; end else begin lx=bx;ly=by;rx=ax;ry=ay; end
        dmaj=dx;dmin=dy; m=lx;n=ly;goal=rx; sl=(ry>=ly);
      end else begin
        if (ay<=by) begin lx=ax;ly=ay;rx=bx;ry=by; end else begin lx=bx;ly=by;rx=ax;ry=ay; end
        dmaj=dy;dmin=dx; m=ly;n=lx;goal=ry; sl=(rx>=lx);
      end
      mslope=sl;
      eps=0;
      em[0]=m; en[0]=n; ecnt=1;
      while (m!=goal) begin
        m=m+1;
        t=eps+dmin;
        if (2*t>=dmaj) begin n=sl?n+1:n-1; eps=t-dmaj; end
        else eps=t;
        em[ecnt]=m; en[ecnt]=n; ecnt=ecnt+1;
      end
    end
  endtask

  task run(input integer ax,input integer ay,input integer bx,input integer by);
    integer i,to,dx,dy,seen_busy;
    begin
      model(ax,ay,bx,by);
      dx=(ax>bx)?ax-bx:bx-ax; dy=(ay>by)?ay-by:by-ay;
      gcnt=0; collecting=0;
      @(negedge clk);
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16; draw=1;
      @(negedge clk); draw=0;
      collecting=1;
      seen_busy=0;
      to=0;
      while (!busy && to<5) begin @(negedge clk); to=to+1; end
      if (busy) seen_busy=1;
      if (!seen_busy && gcnt==0) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o never asserted");
      to=0;
      while (busy && to<3000) begin
        @(negedge clk); to=to+1;
        if (busy && to>4 && xm!==(dx>dy))
          $fatal(1,"FAIL: [REQ_LINE_PREP] x_major_o wrong (%0d,%0d)-(%0d,%0d)",ax,ay,bx,by);
      end
      if (busy) $fatal(1,"FAIL: [REQ_RASTER_DONE] busy_o never deasserted");
      repeat(3) @(negedge clk);
      collecting=0;
      if (valid!==0) $fatal(1,"FAIL: [REQ_RASTER_DONE] valid_o high after completion");
      if (gcnt!==ecnt) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] pixel count %0d exp %0d (%0d,%0d)-(%0d,%0d)",gcnt,ecnt,ax,ay,bx,by);
      for (i=0;i<ecnt;i=i+1)
        if (gm[i]!==em[i] || gn[i]!==en[i]) begin
          if (mslope)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel %0d got (%0d,%0d) exp (%0d,%0d) line (%0d,%0d)-(%0d,%0d)",i,gm[i],gn[i],em[i],en[i],ax,ay,bx,by);
          else
            $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel %0d got (%0d,%0d) exp (%0d,%0d) line (%0d,%0d)-(%0d,%0d)",i,gm[i],gn[i],em[i],en[i],ax,ay,bx,by);
        end
    end
  endtask

  initial begin
    collecting=0; gcnt=0;
    repeat(3) @(negedge clk);
    if (busy!==0 || valid!==0 || xm!==0) $fatal(1,"FAIL: [REQ_RESET] outputs not cleared in reset");
    rst=0;
    repeat(3) @(negedge clk);
    if (busy!==0) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o high while idle");
    run(2,3,12,8);
    run(12,8,2,3);
    run(2,10,12,4);
    run(3,2,8,12);
    run(8,12,3,2);
    run(4,12,9,2);
    run(5,5,15,5);
    run(5,5,5,15);
    run(7,7,7,7);
    run(5,5,15,15);
    run(15,5,5,15);
    run(0,0,40,13);
    run(1,30,37,2);
    run(20,3,3,9);
    run(0,0,10,5);
    // reset mid-line
    x0=0;y0=0;x1=40<<<16;y1=20<<<16; draw=1;
    @(negedge clk); draw=0;
    repeat(5) @(negedge clk);
    rst=1; @(negedge clk); @(negedge clk);
    if (busy!==0 || valid!==0 || xm!==0) $fatal(1,"FAIL: [REQ_RESET] mid-line reset did not clear");
    rst=0; repeat(3) @(negedge clk);
    if (busy!==0) $fatal(1,"FAIL: [REQ_RESET] busy after reset release");
    run(1,1,9,4);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

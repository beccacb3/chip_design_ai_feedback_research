`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, draw=0, rd=1;
  reg rdmode=0;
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
  reg mslope;

  // random read gating (single driver of rd after init)
  always @(negedge clk) if (rdmode) rd = $random;

  // collect pixels only while busy and valid
  always @(negedge clk) if (collecting && busy && valid) begin
    if (gcnt<1024) begin gm[gcnt]=maj; gn[gcnt]=min; end
    gcnt=gcnt+1;
  end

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

  // gated: 1 => random read_pixel_i, order-only pixel check
  task run(input integer ax,input integer ay,input integer bx,input integer by,input integer gated);
    integer i,j,to,dx,dy,found;
    begin
      model(ax,ay,bx,by);
      dx=(ax>bx)?ax-bx:bx-ax; dy=(ay>by)?ay-by:by-ay;
      gcnt=0; collecting=0;
      rdmode=gated; if (!gated) rd=1;
      @(negedge clk);
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16; draw=1;
      @(negedge clk); draw=0;
      collecting=1;
      to=0;
      while (!busy && to<5) begin @(negedge clk); to=to+1; end
      if (!busy) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o never asserted");
      to=0;
      while (busy && to<6000) begin
        @(negedge clk); to=to+1;
        if (busy && to>4 && xm!==(dx>dy))
          $fatal(1,"FAIL: [REQ_LINE_PREP] x_major_o wrong (%0d,%0d)-(%0d,%0d)",ax,ay,bx,by);
      end
      if (busy) $fatal(1,"FAIL: [REQ_RASTER_DONE] busy_o never deasserted");
      // first cycle after busy falls: valid must be cleared
      if (valid!==0) $fatal(1,"FAIL: [REQ_RASTER_DONE] valid_o not cleared when busy_o deasserted");
      collecting=0;
      repeat(3) @(negedge clk);
      rdmode=0; rd=1;
      if (gcnt>ecnt && !gated) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] too many pixels %0d exp %0d (%0d,%0d)-(%0d,%0d)",gcnt,ecnt,ax,ay,bx,by);
      if (!gated && ecnt>2 && gcnt<ecnt-1) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] too few pixels %0d exp %0d (%0d,%0d)-(%0d,%0d)",gcnt,ecnt,ax,ay,bx,by);
      if (gcnt<1 && ecnt>2) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] no valid pixels (%0d,%0d)-(%0d,%0d)",ax,ay,bx,by);
      // ordered match of collected pixels against expected sequence
      j=0;
      for (i=0;i<gcnt && i<1024;i=i+1) begin
        found=0;
        while (j<ecnt && !found) begin
          if (gm[i]==em[j] && gn[i]==en[j]) found=1; else j=j+1;
        end
        if (!found) begin
          if (mslope)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel %0d (%0d,%0d) not on expected path (%0d,%0d)-(%0d,%0d)",i,gm[i],gn[i],ax,ay,bx,by);
          else
            $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel %0d (%0d,%0d) not on expected path (%0d,%0d)-(%0d,%0d)",i,gm[i],gn[i],ax,ay,bx,by);
        end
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
    run(2,3,12,8,0);
    run(12,8,2,3,0);
    run(2,10,12,4,0);
    run(3,2,8,12,0);
    run(8,12,3,2,0);
    run(4,12,9,2,0);
    run(5,5,15,5,0);
    run(5,5,5,15,0);
    run(7,7,7,7,0);
    run(5,5,15,15,0);
    run(15,5,5,15,0);
    run(0,0,40,13,0);
    run(1,30,37,2,0);
    run(20,3,3,9,0);
    run(0,0,10,5,0);
    // off-screen / negative coordinates
    run(-5,-3,6,4,1);
    run(-8,6,3,-4,1);
    // read gating
    run(2,3,12,8,1);
    run(1,1,5,14,1);
    // reset mid-line
    x0=0;y0=0;x1=40<<<16;y1=20<<<16; draw=1;
    @(negedge clk); draw=0;
    repeat(5) @(negedge clk);
    rst=1; @(negedge clk); @(negedge clk);
    if (busy!==0 || valid!==0 || xm!==0) $fatal(1,"FAIL: [REQ_RESET] mid-line reset did not clear");
    rst=0; repeat(3) @(negedge clk);
    if (busy!==0) $fatal(1,"FAIL: [REQ_RESET] busy after reset release");
    run(1,1,9,4,0);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

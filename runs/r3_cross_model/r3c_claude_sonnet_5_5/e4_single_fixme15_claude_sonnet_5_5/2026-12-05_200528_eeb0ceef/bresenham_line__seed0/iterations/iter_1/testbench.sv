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

  integer gm[0:1023], gn[0:1023], gcnt;
  reg collecting;

  always @(negedge clk) if (rdmode) rd = $random;

  always @(negedge clk) if (collecting && busy && valid) begin
    if (gcnt<1024) begin gm[gcnt]=maj; gn[gcnt]=min; end
    gcnt=gcnt+1;
  end

  function integer iabs(input integer v);
    iabs = (v<0) ? -v : v;
  endfunction

  task run(input integer ax,input integer ay,input integer bx,input integer by,
           input integer gated, input integer inside);
    integer i,to,dx,dy,xmj;
    integer mA,nA,mB,nB,dm,dn,dmaj,cross,lo,hi,step,step0,n;
    begin
      dx=iabs(bx-ax); dy=iabs(by-ay);
      xmj=(dx>dy);
      if (xmj) begin mA=ax;nA=ay;mB=bx;nB=by; end
      else     begin mA=ay;nA=ax;mB=by;nB=bx; end
      dm=mB-mA; dn=nB-nA; dmaj=iabs(dm);
      lo=(mA<mB)?mA:mB; hi=(mA<mB)?mB:mA;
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
      if (valid!==0) $fatal(1,"FAIL: [REQ_RASTER_DONE] valid_o not cleared when busy_o deasserted");
      collecting=0;
      repeat(3) @(negedge clk);
      rdmode=0; rd=1;
      if (!gated && inside) begin
        if (gcnt>dmaj+1) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] too many pixels %0d (%0d,%0d)-(%0d,%0d)",gcnt,ax,ay,bx,by);
        if (dmaj>0 && gcnt<dmaj) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] too few pixels %0d (%0d,%0d)-(%0d,%0d)",gcnt,ax,ay,bx,by);
        if (dmaj>0 && gcnt<1) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] no valid pixels");
        if (gcnt>0) begin
          if (!((gm[0]==mA && gn[0]==nA) || (gm[0]==mB && gn[0]==nB)))
            $fatal(1,"FAIL: [REQ_LINE_STATE_INIT] first pixel (%0d,%0d) not an endpoint (%0d,%0d)-(%0d,%0d)",gm[0],gn[0],ax,ay,bx,by);
        end
        if (gcnt==dmaj+1) begin
          if (!((gm[gcnt-1]==mA && gn[gcnt-1]==nA) || (gm[gcnt-1]==mB && gn[gcnt-1]==nB)))
            $fatal(1,"FAIL: [REQ_RASTER_DONE] last pixel (%0d,%0d) not an endpoint (%0d,%0d)-(%0d,%0d)",gm[gcnt-1],gn[gcnt-1],ax,ay,bx,by);
        end
      end
      if (gcnt<1 && dmaj>0 && !gated) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] no valid pixels (%0d,%0d)-(%0d,%0d)",ax,ay,bx,by);
      step0=0;
      for (i=0;i<gcnt && i<1024;i=i+1) begin
        if (gm[i]<lo || gm[i]>hi)
          $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] major %0d out of range (%0d,%0d)-(%0d,%0d)",gm[i],ax,ay,bx,by);
        cross=(gm[i]-mA)*dn-(gn[i]-nA)*dm;
        if (2*iabs(cross)>dmaj)
          $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel %0d (%0d,%0d) not on path (%0d,%0d)-(%0d,%0d)",i,gm[i],gn[i],ax,ay,bx,by);
        if (!gated && i>0) begin
          step=gm[i]-gm[i-1];
          if (iabs(step)!=1)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] major step %0d at pixel %0d (%0d,%0d)-(%0d,%0d)",step,i,ax,ay,bx,by);
          if (step0==0) step0=step;
          else if (step!=step0)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] major direction changed at pixel %0d (%0d,%0d)-(%0d,%0d)",i,ax,ay,bx,by);
          n=gn[i]-gn[i-1];
          if (iabs(n)>1)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor step %0d at pixel %0d (%0d,%0d)-(%0d,%0d)",n,i,ax,ay,bx,by);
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
    run(2,3,12,8,0,1);
    run(12,8,2,3,0,1);
    run(2,10,12,4,0,1);
    run(3,2,8,12,0,1);
    run(8,12,3,2,0,1);
    run(4,12,9,2,0,1);
    run(5,5,15,5,0,1);
    run(5,5,5,15,0,1);
    run(7,7,7,7,0,1);
    run(5,5,15,15,0,1);
    run(15,5,5,15,0,1);
    run(0,0,40,13,0,1);
    run(1,30,37,2,0,1);
    run(20,3,3,9,0,1);
    run(0,0,10,5,0,1);
    run(-5,-3,6,4,1,0);
    run(-8,6,3,-4,1,0);
    run(2,3,12,8,1,1);
    run(1,1,5,14,1,1);
    // reset mid-line
    x0=0;y0=0;x1=40<<<16;y1=20<<<16; draw=1;
    @(negedge clk); draw=0;
    repeat(5) @(negedge clk);
    rst=1; @(negedge clk); @(negedge clk);
    if (busy!==0 || valid!==0 || xm!==0) $fatal(1,"FAIL: [REQ_RESET] mid-line reset did not clear");
    rst=0; repeat(3) @(negedge clk);
    if (busy!==0) $fatal(1,"FAIL: [REQ_RESET] busy after reset release");
    run(1,1,9,4,0,1);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

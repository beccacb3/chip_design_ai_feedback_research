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

  integer gm[0:1023]; integer gn[0:1023]; integer gcnt;

  // read_pixel_i held high for the whole line, except an optional stall window.
  // chk = full path check; stall = pulse rd low mid-line (read_not_requested)
  task run(input integer ax,input integer ay,input integer bx,input integer by,
           input reg chk,input reg stall);
    reg xm; integer t,i,adx,ady,dm,sm,sn,em,en,d1,d2; reg sawbusy;
    reg okfwd, okrev;
    begin
      adx=(bx>ax)?bx-ax:ax-bx; ady=(by>ay)?by-ay:ay-by;
      xm=(adx>ady);
      dm=xm?adx:ady;
      @(negedge clk);
      if(busy!==1'b0) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o high before draw_line_i");
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16;
      draw=1; rd=1; gcnt=0; sawbusy=0;
      @(negedge clk); draw=0;
      if(busy!==1'b1) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o not high after draw_line_i");
      t=0;
      while(t<3000 && !(sawbusy && !busy)) begin
        if(busy) sawbusy=1;
        if(valid!==1'b0 && valid!==1'b1) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] valid_o unknown");
        if(valid===1'b1) begin
          if(xmaj!==xm) $fatal(1,"FAIL: [REQ_LINE_PREP] x_major_o wrong for %0d,%0d->%0d,%0d",ax,ay,bx,by);
          if(gcnt<1024) begin gm[gcnt]=maj; gn[gcnt]=mnr; gcnt=gcnt+1; end
        end
        if(stall && t==6) begin
          rd=0; @(negedge clk); t=t+1; @(negedge clk); t=t+1;
          if(valid!==1'b0) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] valid_o high without read_pixel_i");
          rd=1;
        end
        @(negedge clk); t=t+1;
      end
      if(!sawbusy) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy_o never asserted");
      if(busy!==1'b0) $fatal(1,"FAIL: [REQ_RASTER_DONE] busy_o never deasserted for %0d,%0d->%0d,%0d",ax,ay,bx,by);
      if(valid!==1'b0) $fatal(1,"FAIL: [REQ_RASTER_DONE] valid_o not cleared at end");
      if(gcnt>dm+1) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] too many valid pixels %0d > %0d",gcnt,dm+1);
      if(chk) begin
        if(gcnt<1) $fatal(1,"FAIL: [REQ_RASTER_VALIDITY] no valid pixels");
        if(xm) begin sm=ax; sn=ay; em=bx; en=by; end
        else   begin sm=ay; sn=ax; em=by; en=bx; end
        okfwd=(gm[0]==sm && gn[0]==sn && gm[gcnt-1]==em && gn[gcnt-1]==en);
        okrev=(gm[0]==em && gn[0]==en && gm[gcnt-1]==sm && gn[gcnt-1]==sn);
        if(!(okfwd||okrev))
          $fatal(1,"FAIL: [REQ_LINE_STATE_INIT] endpoints wrong for %0d,%0d->%0d,%0d first %0d,%0d last %0d,%0d",ax,ay,bx,by,gm[0],gn[0],gm[gcnt-1],gn[gcnt-1]);
        if(gcnt!=dm+1)
          $fatal(1,"FAIL: [REQ_RASTER_DONE] pixel count %0d exp %0d for %0d,%0d->%0d,%0d",gcnt,dm+1,ax,ay,bx,by);
        for(i=1;i<gcnt;i=i+1) begin
          d1=gm[i]-gm[i-1]; d2=gn[i]-gn[i-1];
          if(d1!=1 && d1!=-1)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] major step %0d at pixel %0d (%0d,%0d->%0d,%0d)",d1,i,ax,ay,bx,by);
          if(d2<-1 || d2>1)
            $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor step %0d at pixel %0d (%0d,%0d->%0d,%0d)",d2,i,ax,ay,bx,by);
          if(i>1 && d1!=gm[i-1]-gm[i-2])
            $fatal(1,"FAIL: [REQ_RASTER_STEP_POS_SLOPE] major direction changed at %0d",i);
          if(i>1 && d2!=0 && d2!=gn[i-1]-gn[i-2] && (gn[gcnt-1]-gn[0])!=0 && ((gn[gcnt-1]-gn[0])>0)!=(d2>0))
            $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor direction inconsistent at %0d",i);
        end
      end
      repeat(3) @(negedge clk);
      if(busy!==1'b0 || valid!==1'b0) $fatal(1,"FAIL: [REQ_RASTER_DONE] not idle after line");
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    if(busy!==0||valid!==0||xmaj!==0) $fatal(1,"FAIL: [REQ_RESET] outputs not cleared");
    rst=0;
    repeat(3) @(negedge clk);
    if(busy!==0) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy while idle");
    run(10,10,20,14,1,0);
    run(20,14,10,10,1,0);
    run(10,10,14,20,1,0);
    run(14,20,10,10,1,0);
    run(10,20,20,14,1,0);
    run(10,20,14,10,1,0);
    run(14,10,10,20,1,0);
    run(10,10,20,10,1,0);
    run(10,10,10,20,1,0);
    run(10,10,10,10,1,0);
    run(10,10,20,20,1,0);
    run(20,20,10,10,1,0);
    run(10,20,20,10,1,0);
    run(5,5,40,17,1,0);
    run(5,5,17,40,1,0);
    run(3,4,12,9,1,0);
    // read not requested mid-line: valid must drop, line still completes
    run(10,10,30,14,0,1);
    run(10,30,14,10,0,1);
    // partly/fully off-screen lines: loose checks
    run(-10,-10,20,14,0,0);
    run(-20,5,-5,9,0,0);
    run(10,10,10,10,0,0);
    // mid-line reset
    @(negedge clk);
    x0=10<<<16;y0=10<<<16;x1=60<<<16;y1=30<<<16; draw=1; rd=1;
    @(negedge clk); draw=0;
    repeat(5) @(negedge clk);
    rst=1; rd=0; @(negedge clk); @(negedge clk);
    if(busy!==0||valid!==0||xmaj!==0) $fatal(1,"FAIL: [REQ_RESET] mid-line reset not cleared");
    rst=0; repeat(3) @(negedge clk);
    run(3,4,12,9,1,0);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

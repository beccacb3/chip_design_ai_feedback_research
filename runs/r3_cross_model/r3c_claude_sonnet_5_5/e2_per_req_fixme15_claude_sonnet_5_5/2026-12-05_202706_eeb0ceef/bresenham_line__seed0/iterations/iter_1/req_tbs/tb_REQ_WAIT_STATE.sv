module tb_REQ_WAIT_STATE;
  reg clk=0, rst=1;
  reg signed [15:-16] x0=0,y0=0,x1=0,y1=0;
  reg draw=0, rd=0;
  wire busy, xm, valid;
  wire signed [15:0] maj, mino;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mino),.valid_o(valid));
  always #5 clk=~clk;

  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input integer chk_xm, input integer exp_xm, input integer single);
    integer n, cnt, fmaj, fmin, lmaj, lmin;
    integer e0maj, e0min, e1maj, e1min, sx, sy, ex, ey;
    begin
      // expected start/end: leftmost (x-major) or bottommost (y-major)
      if (chk_xm==0) begin
        // choose by |dx|>=|dy|
        if ((ax>bx?ax-bx:bx-ax) >= (ay>by?ay-by:by-ay)) begin
          if (ax<=bx) begin sx=ax;sy=ay;ex=bx;ey=by; end else begin sx=bx;sy=by;ex=ax;ey=ay; end
        end else begin
          if (ay<=by) begin sx=ax;sy=ay;ex=bx;ey=by; end else begin sx=bx;sy=by;ex=ax;ey=ay; end
        end
      end else begin
        if (exp_xm==1) begin
          if (ax<=bx) begin sx=ax;sy=ay;ex=bx;ey=by; end else begin sx=bx;sy=by;ex=ax;ey=ay; end
        end else begin
          if (ay<=by) begin sx=ax;sy=ay;ex=bx;ey=by; end else begin sx=bx;sy=by;ex=ax;ey=ay; end
        end
      end
      if (chk_xm==1 && exp_xm==1) begin e0maj=sx;e0min=sy;e1maj=ex;e1min=ey; end
      else if (chk_xm==1) begin e0maj=sy;e0min=sx;e1maj=ey;e1min=ex; end
      else begin
        if ((ax>bx?ax-bx:bx-ax) >= (ay>by?ay-by:by-ay)) begin e0maj=sx;e0min=sy;e1maj=ex;e1min=ey; end
        else begin e0maj=sy;e0min=sx;e1maj=ey;e1min=ex; end
      end
      @(negedge clk);
      x0=ax<<<16; y0=ay<<<16; x1=bx<<<16; y1=by<<<16;
      draw=1; rd=1;
      @(negedge clk); draw=0;
      // one cycle after draw captured: busy high, valid low
      if (busy!==1'b1) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy not high after draw");
      if (valid!==1'b0) $fatal(1,"FAIL: [REQ_WAIT_STATE] valid not low after draw");
      cnt=0; n=0; fmaj=0; fmin=0; lmaj=0; lmin=0;
      while (busy===1'b1 && n<2000) begin
        if (valid===1'b1) begin
          if (cnt==0) begin fmaj=maj; fmin=mino; end
          lmaj=maj; lmin=mino; cnt=cnt+1;
        end
        @(negedge clk); n=n+1;
      end
      if (n>=2000) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy never deasserted");
      if (valid===1'b1) begin
        if (cnt==0) begin fmaj=maj; fmin=mino; end
        lmaj=maj; lmin=mino; cnt=cnt+1;
      end
      rd=0;
      if (cnt==0) $fatal(1,"FAIL: [REQ_WAIT_STATE] no valid pixels");
      if (chk_xm==1 && n>0) begin end
      if (fmaj!==e0maj || fmin!==e0min)
        $fatal(1,"FAIL: [REQ_WAIT_STATE] wrong first pixel got %0d,%0d exp %0d,%0d",fmaj,fmin,e0maj,e0min);
      if (lmaj!==e1maj || lmin!==e1min)
        $fatal(1,"FAIL: [REQ_WAIT_STATE] wrong last pixel got %0d,%0d exp %0d,%0d",lmaj,lmin,e1maj,e1min);
      if (single==1 && cnt!=1)
        $fatal(1,"FAIL: [REQ_WAIT_STATE] single point count %0d",cnt);
    end
  endtask

  integer i;
  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    // idle check
    for (i=0;i<6;i=i+1) begin
      @(negedge clk);
      if (busy!==1'b0 || valid!==1'b0)
        $fatal(1,"FAIL: [REQ_WAIT_STATE] not idle without draw");
    end
    run(2,3,12,6,1,1,0);     // x_normal
    run(12,6,2,3,1,1,0);     // x_reversed
    run(3,2,6,12,1,0,0);     // y_normal
    run(6,12,3,2,1,0,0);     // y_reversed
    run(1,5,10,5,1,1,0);     // horizontal
    run(7,1,7,11,1,0,0);     // vertical
    run(4,4,4,4,0,0,1);      // single point
    // idle again after
    repeat(3) @(negedge clk);
    if (busy!==1'b0) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy stuck high");
    $display("PASS: [REQ_WAIT_STATE]");
    $finish;
  end
endmodule

module tb_REQ_RASTER_STEP_NEG_SLOPE;
  reg clk=0, rst=1, draw=0, rd=0;
  reg signed [15:-16] x0,y0,x1,y1;
  wire busy, xm, valid;
  wire signed [15:0] maj, mnr;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mnr),.valid_o(valid));
  always #5 clk=~clk;

  task automatic run(input integer ax, input integer ay, input integer bx, input integer by);
    integer n, cnt, pm, pn, dx, dy, adx, ady, ideal_num, tmo, d, e, firstmaj, lastmaj;
    reg expx, have;
    begin
      x0={ax[15:0],16'b0}; y0={ay[15:0],16'b0};
      x1={bx[15:0],16'b0}; y1={by[15:0],16'b0};
      dx=bx-ax; dy=by-ay; adx=dx<0?-dx:dx; ady=dy<0?-dy:dy;
      expx=(adx>=ady);
      @(negedge clk); draw=1; rd=1;
      @(negedge clk); draw=0;
      cnt=0; have=0; tmo=0; pm=0; pn=0; firstmaj=0; lastmaj=0;
      while (tmo<2000 && (cnt==0 || busy || valid)) begin
        @(posedge clk); #1;
        tmo=tmo+1;
        if (valid) begin
          if (xm!==expx) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o wrong");
          if (have) begin
            d=maj-pm;
            if (d!==1 && d!==-1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] major step not +-1");
            if (xm && d!==1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major must increment");
            if (!xm && d!==-1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major must decrement");
            e=mnr-pn;
            if (e>1 || e<-1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor step too large");
            if (xm && e>0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor must not increment on x-major neg slope");
          end else firstmaj=maj;
          have=1; pm=maj; pn=mnr; lastmaj=maj; cnt=cnt+1;
          // ideal line check
          if (xm) begin
            // y = ay + dy*(x-ax)/dx
            ideal_num = (ay*dx + dy*(maj-ax));
            d = mnr*dx - ideal_num; if (d<0) d=-d;
            if (2*d > adx) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major pixel off line");
          end else begin
            ideal_num = (ax*dy + dx*(maj-ay));
            d = mnr*dy - ideal_num; if (d<0) d=-d;
            if (2*d > ady) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major pixel off line");
          end
        end
      end
      n=(adx>=ady)?adx+1:ady+1;
      if (cnt!==n) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel count %0d expected %0d",cnt,n);
      if (xm) begin
        if (!((firstmaj==ax && lastmaj==bx))) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x endpoints");
      end else begin
        if (!(firstmaj==ay && lastmaj==by) && !(firstmaj==by && lastmaj==ay))
          $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y endpoints");
      end
      rd=0;
      repeat(3) @(posedge clk);
    end
  endtask

  initial begin
    x0=0;y0=0;x1=0;y1=0;
    repeat(3) @(negedge clk); rst=0;
    repeat(2) @(negedge clk);
    // x-major, negative slope (y decreasing)
    run(10,20,20,10);   // 45 deg
    run(10,30,30,20);   // minor decrements sometimes
    run(5,12,25,10);    // shallow
    run(2,9,12,2);
    // y-major, negative slope
    run(10,30,20,10);
    run(4,40,9,20);
    run(3,15,6,2);
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule

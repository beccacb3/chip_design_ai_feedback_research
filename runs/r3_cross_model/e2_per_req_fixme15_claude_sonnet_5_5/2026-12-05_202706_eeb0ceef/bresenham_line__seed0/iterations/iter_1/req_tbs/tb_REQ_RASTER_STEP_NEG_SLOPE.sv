module tb_REQ_RASTER_STEP_NEG_SLOPE;
  reg clk=0, rst=1, draw=0, rd=0;
  reg signed [15:-16] x0,y0,x1,y1;
  wire busy, xm, valid;
  wire signed [15:0] maj, mnr;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mnr),.valid_o(valid));
  always #5 clk=~clk;

  integer cov_ydec, cov_xinc, cov_minor_dec, cov_minor_stay;
  integer cov_ymin_dec, cov_ymin_stay;

  // Lines are non-tie (|dx| != |dy|) and have negative geometric slope.
  task automatic run(input integer ax, input integer ay, input integer bx, input integer by);
    integer cnt, pm, pn, dx, dy, adx, ady, num, tmo, d, e, n, firstmaj, lastmaj, lo, hi;
    reg expx, have, obsx;
    begin
      x0={ax[15:0],16'b0}; y0={ay[15:0],16'b0};
      x1={bx[15:0],16'b0}; y1={by[15:0],16'b0};
      dx=bx-ax; dy=by-ay; adx=dx<0?-dx:dx; ady=dy<0?-dy:dy;
      expx=(adx>ady);
      n=expx?adx+1:ady+1;
      @(negedge clk); draw=1; rd=1;
      @(negedge clk); draw=0;
      cnt=0; have=0; tmo=0; pm=0; pn=0; firstmaj=0; lastmaj=0; obsx=expx;
      while (tmo<3000 && cnt<n) begin
        @(posedge clk); #1;
        tmo=tmo+1;
        if (valid && !(have && maj==pm && mnr==pn)) begin
          if (!have) obsx=xm;
          if (xm!==expx) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x_major_o wrong");
          if (have) begin
            d=maj-pm; e=mnr-pn;
            if (d!==1 && d!==-1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] major step not +-1");
            if (e>1 || e<-1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor step too large");
            if (xm) begin
              if (d!==1) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major must increment major");
              if (e>0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor must not increment on neg slope");
              cov_xinc=cov_xinc+1;
              if (e==-1) cov_minor_dec=cov_minor_dec+1; else cov_minor_stay=cov_minor_stay+1;
            end else begin
              if (d*e>0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor moves wrong way vs major for neg slope");
              if (d==-1) cov_ydec=cov_ydec+1;
              if (e!=0) cov_ymin_dec=cov_ymin_dec+1; else cov_ymin_stay=cov_ymin_stay+1;
            end
          end else firstmaj=maj;
          have=1; pm=maj; pn=mnr; lastmaj=maj; cnt=cnt+1;
          if (xm) begin
            num = ay*dx + dy*(maj-ax);
            d = mnr*dx - num; if (d<0) d=-d;
            if (2*d > adx) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major pixel off line");
          end else begin
            num = ax*dy + dx*(maj-ay);
            d = mnr*dy - num; if (d<0) d=-d;
            if (2*d > ady) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major pixel off line");
          end
        end
      end
      if (cnt!==n) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] pixel count %0d expected %0d",cnt,n);
      if (expx) begin
        if (firstmaj!=ax || lastmaj!=bx)
          $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x endpoints");
      end else begin
        lo = ay<by?ay:by; hi = ay<by?by:ay;
        if (!((firstmaj==lo && lastmaj==hi) || (firstmaj==hi && lastmaj==lo)))
          $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y endpoints");
      end
      // allow DUT to finish and return idle
      tmo=0;
      while (busy && tmo<3000) begin @(posedge clk); tmo=tmo+1; end
      if (busy) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] busy never deasserted");
      rd=0;
      repeat(3) @(posedge clk);
    end
  endtask

  initial begin
    cov_ydec=0; cov_xinc=0; cov_minor_dec=0; cov_minor_stay=0; cov_ymin_dec=0; cov_ymin_stay=0;
    x0=0;y0=0;x1=0;y1=0;
    repeat(3) @(negedge clk); rst=0;
    repeat(2) @(negedge clk);
    // x-major, negative slope (y decreasing as x increases)
    run(10,30,30,20);
    run(5,12,25,10);
    run(2,9,12,2);
    run(0,20,16,5);
    // y-major, negative slope
    run(10,30,20,10);
    run(4,40,9,20);
    run(3,15,6,2);
    run(0,25,7,5);
    if (cov_xinc==0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] x-major neg slope not exercised");
    if (cov_minor_dec==0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor decrement never observed");
    if (cov_minor_stay==0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor no-decrement never observed");
    if (cov_ymin_dec==0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major minor step never observed");
    if (cov_ymin_stay==0) $fatal(1,"FAIL: [REQ_RASTER_STEP_NEG_SLOPE] y-major minor hold never observed");
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
  end
endmodule

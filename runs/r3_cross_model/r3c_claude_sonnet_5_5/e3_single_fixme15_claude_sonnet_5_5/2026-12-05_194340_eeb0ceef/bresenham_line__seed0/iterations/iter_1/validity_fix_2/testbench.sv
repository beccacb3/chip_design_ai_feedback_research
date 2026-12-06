`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, draw=0, rd=0;
  reg signed [15:-16] x0=0,y0=0,x1=0,y1=0;
  wire busy, xm, valid;
  wire signed [15:0] maj, mnr;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mnr),.valid_o(valid));
  always #5 clk=~clk;

  integer cnt, tmo;
  integer pm, pn, sm, sn, em, en;
  integer am, an, bm, bn;
  integer dx, dy, adx, ady, expx, dm;
  integer dirm, dirn;

  // strict=1: full pixel checks (on-screen lines); read_en=0: no read requests
  task run(input integer ax, input integer ay, input integer bx, input integer by,
           input integer strict, input integer read_en);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      dx = bx-ax; dy = by-ay;
      adx = dx<0 ? -dx : dx; ady = dy<0 ? -dy : dy;
      expx = (adx > ady);
      if (expx) begin
        am=ax; an=ay; bm=bx; bn=by; dm = adx;
      end else begin
        am=ay; an=ax; bm=by; bn=bx; dm = ady;
      end
      rd = read_en; draw = 1;
      @(negedge clk); draw = 0;
      cnt = 0; tmo = 0;
      pm = 0; pn = 0; sm = 0; sn = 0; em = 0; en = 0; dirm = 0; dirn = 0;
      while (tmo < 2000 && !(tmo > 3 && !busy)) begin
        @(posedge clk); #1;
        tmo = tmo + 1;
        if (tmo == 2 && !busy)
          $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o not high after draw");
        if (valid && strict != 0) begin
          if (cnt == 0) begin
            if (maj == am && mnr == an) begin
              sm=am; sn=an; em=bm; en=bn;
            end else if (maj == bm && mnr == bn) begin
              sm=bm; sn=bn; em=am; en=an;
            end else
              $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] first pixel wrong %0d,%0d exp (%0d,%0d) or (%0d,%0d)", maj, mnr, am, an, bm, bn);
            dirm = (em > sm) ? 1 : ((em < sm) ? -1 : 0);
            dirn = (en > sn) ? 1 : ((en < sn) ? -1 : 0);
            if (xm !== expx[0])
              $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_o wrong");
            pm = maj; pn = mnr; cnt = cnt + 1;
          end else if (maj == pm && mnr == pn) begin
            // repeated sample of same pixel
          end else begin
            if ((maj - pm) != dirm)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] major step %0d exp %0d", maj-pm, dirm);
            if ((mnr - pn) != 0 && (mnr - pn) != dirn)
              $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] minor step %0d invalid (dir %0d)", mnr-pn, dirn);
            pm = maj; pn = mnr; cnt = cnt + 1;
          end
        end
      end
      if (tmo >= 2000) $fatal(1, "FAIL: [REQ_RASTER_DONE] timeout, busy stuck");
      if (strict != 0 && read_en != 0) begin
        if (cnt < 1) $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] no valid pixels");
        if (pm !== em) $fatal(1, "FAIL: [REQ_RASTER_DONE] last major %0d exp %0d", pm, em);
        if (pn !== en) $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] last minor %0d exp %0d", pn, en);
        if (cnt != dm+1) $fatal(1, "FAIL: [REQ_RASTER_DONE] pixel count %0d exp %0d", cnt, dm+1);
      end
      // stop reads, let FSM settle in wait_state, then check cleared outputs
      rd = 0;
      repeat (3) @(posedge clk);
      #1;
      if (valid !== 0) $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o not cleared");
      if (busy !== 0) $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o not cleared");
      repeat (2) @(posedge clk);
    end
  endtask

  initial begin
    repeat (3) @(posedge clk);
    #1;
    if (busy !== 0 || valid !== 0 || xm !== 0)
      $fatal(1, "FAIL: [REQ_RESET] outputs not cleared");
    @(negedge clk); rst = 0;
    repeat (3) @(posedge clk);
    #1;
    if (busy !== 0) $fatal(1, "FAIL: [REQ_WAIT_STATE] busy while idle");
    run(0,0,10,3,1,1);
    run(10,3,0,0,1,1);
    run(0,0,3,10,1,1);
    run(3,10,0,0,1,1);
    run(0,10,10,0,1,1);
    run(10,0,0,10,1,1);
    run(0,5,12,5,1,1);
    run(4,0,4,9,1,1);
    run(4,9,4,0,1,1);
    run(5,5,5,5,1,1);
    run(0,0,8,8,1,1);
    run(8,8,0,0,1,1);
    run(2,9,7,1,1,1);
    run(1,1,20,4,1,1);
    run(20,4,1,1,1,1);
    // no read requested: line must still complete
    run(0,0,9,4,0,0);
    run(0,0,3,7,0,0);
    // off-screen / negative coordinates: completion and clearing only
    run(0,0,8,-8,0,1);
    run(0,0,3,-10,0,1);
    run(5,-2,-7,1,0,1);
    run(-6,-3,4,2,0,1);
    run(-5,-5,-1,-9,0,0);
    // reset mid-line
    @(negedge clk);
    x0=0; y0=0; x1=20<<<16; y1=5<<<16; draw=1; rd=1;
    @(negedge clk); draw=0;
    repeat (3) @(negedge clk);
    rst=1;
    @(posedge clk); #1;
    if (busy!==0 || valid!==0 || xm!==0)
      $fatal(1, "FAIL: [REQ_RESET] mid-line reset not clearing");
    @(negedge clk); rst=0; rd=0;
    repeat (3) @(posedge clk);
    run(0,0,6,2,1,1);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

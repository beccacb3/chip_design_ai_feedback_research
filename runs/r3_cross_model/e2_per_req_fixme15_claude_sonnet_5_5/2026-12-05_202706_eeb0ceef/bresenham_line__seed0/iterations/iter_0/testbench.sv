`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  parameter PW = 16;
  parameter SW = 16;
  reg clk_i = 0;
  reg rst_i = 0;
  reg signed [PW-1:-SW] p0x = 0, p0y = 0, p1x = 0, p1y = 0;
  reg draw_line_i = 0, read_pixel_i = 0;
  wire busy_o, valid_o, x_major_o;
  wire signed [PW-1:0] major_o, minor_o;

  bresenham_line dut(.clk_i(clk_i), .rst_i(rst_i),
    .pixel0_x_i(p0x), .pixel0_y_i(p0y), .pixel1_x_i(p1x), .pixel1_y_i(p1y),
    .draw_line_i(draw_line_i), .read_pixel_i(read_pixel_i),
    .busy_o(busy_o), .x_major_o(x_major_o), .major_o(major_o),
    .minor_o(minor_o), .valid_o(valid_o));

  always #5 clk_i = ~clk_i;

  task tick; begin @(posedge clk_i); #1; end endtask

  task chk_idle(input [255:0] tag);
  begin
    if (busy_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] busy_o not 0 %0s", tag); end
    if (valid_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] valid_o not 0 %0s", tag); end
    if (x_major_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] x_major_o not 0 %0s", tag); end
  end
  endtask

  task start_line(input integer x0, input integer y0, input integer x1, input integer y1);
  begin
    p0x = x0 <<< SW; p0y = y0 <<< SW; p1x = x1 <<< SW; p1y = y1 <<< SW;
    draw_line_i = 1; tick; draw_line_i = 0;
  end
  endtask

  integer i, k;
  initial begin
    // initial reset
    rst_i = 1;
    tick; tick;
    chk_idle("initial reset");
    rst_i = 0;
    tick; tick;
    chk_idle("idle after release");

    // reset mid-line, at various delays
    for (k = 0; k < 6; k = k + 1) begin
      start_line(2, 3, 30, 12 + k);
      read_pixel_i = 1;
      for (i = 0; i < k; i = i + 1) tick;
      tick; tick;
      if (busy_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] DUT not busy before reset"); end
      rst_i = 1;
      tick;
      chk_idle("during reset");
      tick;
      chk_idle("during reset held");
      if (major_o !== 0 || minor_o !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] major/minor not cleared"); end
      rst_i = 0;
      read_pixel_i = 0;
      for (i = 0; i < 4; i = i + 1) begin
        tick;
        chk_idle("after release, no draw");
      end
    end

    // reset with draw_line_i high: should stay idle while reset asserted
    rst_i = 1;
    start_line(0, 0, 10, 20);
    tick;
    chk_idle("draw during reset");
    rst_i = 0;

    // after reset, y-major line works (FSM back to wait)
    tick; tick;
    start_line(0, 0, 3, 10);
    read_pixel_i = 1;
    for (i = 0; i < 4; i = i + 1) tick;
    if (busy_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] no busy after reset-release draw"); end
    read_pixel_i = 0;

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WAIT_STATE =====
module tb_REQ_WAIT_STATE;
    reg __req_done = 1'b0;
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
      if (busy!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy not high after draw"); end
      if (valid!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] valid not low after draw"); end
      cnt=0; n=0; fmaj=0; fmin=0; lmaj=0; lmin=0;
      while (busy===1'b1 && n<2000) begin
        if (valid===1'b1) begin
          if (cnt==0) begin fmaj=maj; fmin=mino; end
          lmaj=maj; lmin=mino; cnt=cnt+1;
        end
        @(negedge clk); n=n+1;
      end
      if (n>=2000) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy never deasserted"); end
      if (valid===1'b1) begin
        if (cnt==0) begin fmaj=maj; fmin=mino; end
        lmaj=maj; lmin=mino; cnt=cnt+1;
      end
      rd=0;
      if (cnt==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] no valid pixels"); end
      if (chk_xm==1 && n>0) begin end
      if (fmaj!==e0maj || fmin!==e0min)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] wrong first pixel got %0d,%0d exp %0d,%0d",fmaj,fmin,e0maj,e0min); end
      if (lmaj!==e1maj || lmin!==e1min)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] wrong last pixel got %0d,%0d exp %0d,%0d",lmaj,lmin,e1maj,e1min); end
      if (single==1 && cnt!=1)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] single point count %0d",cnt); end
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
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] not idle without draw"); end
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
    if (busy!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WAIT_STATE] busy stuck high"); end
    $display("PASS: [REQ_WAIT_STATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RASTER_DONE =====
module tb_REQ_RASTER_DONE;
    reg __req_done = 1'b0;
  reg clk = 0;
  reg rst = 1;
  reg signed [31:0] x0, y0, x1, y1;
  reg draw = 0, rd = 0;
  wire busy, xm, valid;
  wire signed [15:0] maj, min;

  bresenham_line dut(.clk_i(clk), .rst_i(rst),
    .pixel0_x_i(x0), .pixel0_y_i(y0), .pixel1_x_i(x1), .pixel1_y_i(y1),
    .draw_line_i(draw), .read_pixel_i(rd),
    .busy_o(busy), .x_major_o(xm), .major_o(maj), .minor_o(min), .valid_o(valid));

  always #5 clk = ~clk;

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RASTER_DONE] %0s", msg); end
    end
  endtask

  task start_line(input integer ax, input integer ay, input integer bx, input integer by);
    begin
      @(negedge clk);
      x0 = ax <<< 16; y0 = ay <<< 16; x1 = bx <<< 16; y1 = by <<< 16;
      draw = 1;
      @(negedge clk);
      draw = 0;
    end
  endtask

  // wait for busy to fall, with read held as given
  task wait_done(input integer maxc, input reg rdval);
    integer i;
    reg done;
    begin
      done = 0;
      rd = rdval;
      for (i = 0; i < maxc && !done; i = i + 1) begin
        @(negedge clk);
        if (!busy) done = 1;
      end
      if (!done) fail("busy_o never deasserted");
      if (valid !== 1'b0) fail("valid_o not cleared when busy_o deasserted");
    end
  endtask

  task check_idle(input integer n);
    integer i;
    begin
      rd = 0;
      for (i = 0; i < n; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b0) fail("busy_o not low in wait_state");
        if (valid !== 1'b0) fail("valid_o not low in wait_state");
      end
    end
  endtask

  task line_complete(input integer ax, input integer ay, input integer bx, input integer by);
    integer i;
    reg seen;
    begin
      rd = 1;
      start_line(ax, ay, bx, by);
      seen = busy;
      for (i = 0; i < 3 && !seen; i = i + 1) begin
        @(negedge clk);
        if (busy) seen = 1;
      end
      if (!seen) fail("busy_o did not assert after draw_line_i");
      wait_done(200, 1);
      check_idle(6);
    end
  endtask

  task line_no_read(input integer ax, input integer ay, input integer bx, input integer by);
    integer i;
    begin
      rd = 0;
      start_line(ax, ay, bx, by);
      for (i = 0; i < 20; i = i + 1) begin
        @(negedge clk);
        if (busy !== 1'b1) fail("busy_o dropped before pixels were read");
      end
      wait_done(200, 1);
      check_idle(6);
    end
  endtask

  initial begin
    x0 = 0; y0 = 0; x1 = 0; y1 = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    check_idle(3);

    line_complete(0, 0, 3, 1);
    line_complete(0, 0, 1, 4);
    line_complete(5, 5, 5, 5);
    line_complete(4, 3, 0, 0);
    line_no_read(0, 0, 3, 1);
    line_no_read(0, 0, 2, 5);
    // back to back after completion
    line_complete(1, 1, 6, 3);

    $display("PASS: [REQ_RASTER_DONE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module bresenham_line_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WAIT_STATE u_REQ_WAIT_STATE();
    tb_REQ_RASTER_DONE u_REQ_RASTER_DONE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WAIT_STATE.__req_done && u_REQ_RASTER_DONE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

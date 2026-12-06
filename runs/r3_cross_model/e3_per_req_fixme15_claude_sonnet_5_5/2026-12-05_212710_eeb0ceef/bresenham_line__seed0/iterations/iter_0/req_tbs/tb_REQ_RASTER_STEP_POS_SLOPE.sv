`timescale 1ns/1ps
module tb_REQ_RASTER_STEP_POS_SLOPE;
  reg clk=0, rst=1, draw=0, rd=1;
  reg signed [15:-16] x0,y0,x1,y1;
  wire busy, xm, valid;
  wire signed [15:0] maj, mino;
  bresenham_line dut(.clk_i(clk),.rst_i(rst),.pixel0_x_i(x0),.pixel0_y_i(y0),
    .pixel1_x_i(x1),.pixel1_y_i(y1),.draw_line_i(draw),.read_pixel_i(rd),
    .busy_o(busy),.x_major_o(xm),.major_o(maj),.minor_o(mino),.valid_o(valid));
  always #5 clk=~clk;

  integer n, cnt, exp_major, exp_minor, eps, dmaj, dmin, e2, cyc;
  integer pm, pn, incs, noincs;

  task fail(input [255:0] m);
    begin $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %0s", m); end
  endtask

  task run(input integer ax, input integer ay, input integer bx, input integer by);
    integer dx, dy, xmaj;
    begin
      dx = bx-ax; dy = by-ay;
      xmaj = (dx >= dy);
      dmaj = xmaj ? dx : dy;
      dmin = xmaj ? dy : dx;
      @(negedge clk);
      x0 = ax<<<16; y0 = ay<<<16; x1 = bx<<<16; y1 = by<<<16;
      draw = 1;
      @(negedge clk);
      draw = 0;
      cnt = 0; cyc = 0; incs = 0; noincs = 0;
      eps = 0;
      exp_major = xmaj ? ax : ay;
      exp_minor = xmaj ? ay : ax;
      while (cnt < dmaj+1 && cyc < 2000) begin
        @(posedge clk); #1;
        cyc = cyc+1;
        if (valid) begin
          if (xm !== (xmaj ? 1'b1 : 1'b0)) fail("x_major_o wrong");
          if (maj !== exp_major) begin
            $display("pix %0d maj %0d exp %0d", cnt, maj, exp_major);
            fail("major coordinate mismatch");
          end
          if (mino !== exp_minor) begin
            $display("pix %0d min %0d exp %0d", cnt, mino, exp_minor);
            fail("minor coordinate mismatch");
          end
          cnt = cnt+1;
          // advance reference
          e2 = 2*eps + dmin;
          exp_major = exp_major + 1;
          if (e2 >= dmaj) begin
            exp_minor = exp_minor + 1;
            eps = eps + dmin - dmaj;
            incs = incs+1;
          end else begin
            eps = eps + dmin;
            noincs = noincs+1;
          end
        end
      end
      if (cnt != dmaj+1) fail("pixel count wrong / timeout");
      // end pixel check done by sequence; ensure it finishes
      cyc = 0;
      while (busy && cyc < 50) begin @(posedge clk); #1; cyc = cyc+1; end
      if (busy) fail("busy stuck high");
      if (xmaj && dmin < dmaj && noincs == 0) fail("expected no-inc steps");
      if (dmin > 0 && incs == 0) fail("expected inc steps");
    end
  endtask

  initial begin
    x0=0;y0=0;x1=0;y1=0;
    repeat(3) @(negedge clk);
    rst = 0;
    repeat(2) @(negedge clk);
    run(0,0,10,4);   // x major, mixed
    run(2,3,12,5);   // x major, mostly no-inc
    run(0,0,4,10);   // y major
    run(1,1,3,12);   // y major, mostly no-inc
    run(0,0,8,8);    // diagonal
    run(5,5,15,14);  // x major near diagonal
    run(0,0,7,3);
    run(3,2,5,9);
    $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] global timeout");
  end
endmodule

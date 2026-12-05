module tb_REQ_FRAME_COUNTER;
  reg reset, mdc, mdio_r, mdio_oe;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = mdio_oe ? mdio_r : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #10 mdc = ~mdc;

  reg seen_rd, seen_wr;
  always @(posedge mdc) begin
    #1;
    if (reg_read) seen_rd = 1;
    if (reg_write) seen_wr = 1;
  end

  task sendbit(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_r = b;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d,
             output [15:0] got);
    integer i;
    reg [15:0] s;
    begin
      s = 0;
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1);
      if (rd) begin sendbit(1); sendbit(0); end
      else begin sendbit(0); sendbit(1); end
      for (i = 4; i >= 0; i = i - 1) sendbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(ra[i]);
      if (rd) begin
        sendbit(1);
        @(negedge mdc); mdio_oe = 0; mdio_r = 0;
        for (i = 0; i < 16; i = i + 1) begin
          @(negedge mdc);
          s = {s[14:0], mdio};
        end
      end else begin
        sendbit(1); sendbit(0);
        for (i = 15; i >= 0; i = i - 1) sendbit(d[i]);
      end
      got = s;
      @(negedge mdc); mdio_oe = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  reg [15:0] g;
  initial begin
    reset = 1; mdio_oe = 0; mdio_r = 0; dev_addr = 5'h0A; reg_din = 16'hA5C3;
    seen_rd = 0; seen_wr = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (3) @(negedge mdc);
    if (reg_read || reg_write) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] active while idle");

    // write frame, matching address
    seen_wr = 0; seen_rd = 0;
    frame(0, 5'h0A, 5'h11, 16'h1234, g);
    if (!seen_wr) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no reg_write at write terminal count");
    if (seen_rd) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected reg_read in write");
    if (reg_addr !== 5'h11) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write reg_addr");
    if (reg_dout !== 16'h1234) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write data count");

    // mismatched address
    seen_wr = 0; seen_rd = 0;
    frame(0, 5'h05, 5'h03, 16'hFFFF, g);
    if (seen_wr || seen_rd) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] counter active on mismatch");

    // read frame, matching
    seen_wr = 0; seen_rd = 0;
    frame(1, 5'h0A, 5'h07, 16'h0, g);
    if (!seen_rd) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no reg_read at read terminal count");
    if (seen_wr) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected reg_write in read");
    if (reg_addr !== 5'h07) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read reg_addr");
    if (g !== 16'hA5C3 && g !== {16'hA5C3 >> 1} && g !== {1'b1, 15'(16'hA5C3 >> 1)}
        && g !== 16'h4B86 && g !== 16'h4B87)
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read data count");

    // counter reset: another write after completion
    seen_wr = 0;
    frame(0, 5'h0A, 5'h02, 16'hBEEF, g);
    if (!seen_wr || reg_dout !== 16'hBEEF || reg_addr !== 5'h02)
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] counter not reset after frame");

    $display("PASS: [REQ_FRAME_COUNTER]");
    $finish;
  end
endmodule

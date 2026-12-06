`timescale 1ns/1ps
module tb_REQ_FRAME_COUNTER;
  reg reset = 1, mdc = 0;
  reg host_oe = 1, host_val = 1;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'hA5C3;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = host_oe ? host_val : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #5 mdc = ~mdc;

  integer rd_cnt, wr_cnt;
  always @(posedge mdc) begin
    if (reg_read === 1'b1) rd_cnt = rd_cnt + 1;
    if (reg_write === 1'b1) wr_cnt = wr_cnt + 1;
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      host_oe = 1; host_val = b;
    end
  endtask

  task fail(input [255:0] m);
    begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %0s", m);
    end
  endtask

  reg [15:0] rdata;
  // send frame; pre = preamble length, rd = read op
  task frame(input integer pre, input rd, input [4:0] pa, input [4:0] ra,
             input [15:0] d);
    integer i;
    begin
      rdata = 0;
      for (i = 0; i < pre; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);
      bit_out(rd ? 1 : 0); bit_out(rd ? 0 : 1);
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      if (rd) begin
        bit_out(1'bz);
        @(negedge mdc); host_oe = 0;
        for (i = 15; i >= 0; i = i - 1) begin
          @(posedge mdc); #1;
          rdata[i] = mdio;
        end
        @(negedge mdc);
        host_oe = 1; host_val = 1;
      end else begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end
      bit_out(1);
      repeat (3) bit_out(1);
    end
  endtask

  integer k;
  initial begin
    rd_cnt = 0; wr_cnt = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    // counter disabled: idle high
    repeat (80) bit_out(1);
    if (rd_cnt != 0 || wr_cnt != 0) fail("activity while idle");

    // write terminal counts: matching write
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 0, 5'h09, 5'h13, 16'h1EAD);
    if (wr_cnt == 0) fail("write not asserted after full frame");
    if (rd_cnt != 0) fail("read asserted on write");
    if (reg_addr !== 5'h13) fail("write reg addr mismatch");
    if (reg_dout !== 16'h1EAD) fail("write data mismatch");

    // read terminal counts
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 1, 5'h09, 5'h07, 16'h0);
    if (rd_cnt == 0) fail("read not asserted");
    if (wr_cnt != 0) fail("write asserted on read");
    if (reg_addr !== 5'h07) fail("read reg addr mismatch");
    if (rdata !== reg_din) fail("read data mismatch");

    // non matching phy
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 0, 5'h0A, 5'h01, 16'hFFFF);
    frame(32, 1, 5'h0A, 5'h01, 16'h0);
    if (rd_cnt != 0 || wr_cnt != 0) fail("non-matching phy activity");

    // back-to-back frames: counter reset at frame end
    for (k = 0; k < 3; k = k + 1) begin
      wr_cnt = 0;
      frame(32, 0, 5'h09, k + 1, 16'h1000 + k);
      if (wr_cnt == 0) fail("back-to-back write missed");
      if (reg_addr !== k + 1) fail("b2b addr");
      if (reg_dout !== 16'h1000 + k) fail("b2b data");
    end

    // aborted frame: partial frame, then error (zeros), then valid frame
    repeat (32) bit_out(1);
    bit_out(0); bit_out(1); bit_out(0); bit_out(1);
    for (k = 0; k < 6; k = k + 1) bit_out(k[0]);
    for (k = 0; k < 40; k = k + 1) bit_out(1);
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 0, 5'h09, 5'h1F, 16'h7777);
    if (wr_cnt == 0) fail("write after abort missed");
    if (reg_addr !== 5'h1F) fail("addr after abort");
    if (reg_dout !== 16'h7777) fail("data after abort");

    // read after abort
    rd_cnt = 0;
    frame(32, 1, 5'h09, 5'h02, 16'h0);
    if (rd_cnt == 0) fail("read after abort missed");
    if (rdata !== reg_din) fail("read data after abort");

    $display("PASS: [REQ_FRAME_COUNTER]");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] timeout");
  end
endmodule

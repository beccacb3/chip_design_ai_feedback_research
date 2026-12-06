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

  // Sticky monitors
  integer rd_cnt, wr_cnt;
  always @(reg_read)  if (reg_read === 1'b1)  rd_cnt = rd_cnt + 1;
  always @(reg_write) if (reg_write === 1'b1) wr_cnt = wr_cnt + 1;
  always @(posedge mdc) begin
    if (reg_read === 1'b1)  rd_cnt = rd_cnt + 1;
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

  localparam NCAP = 34;
  reg [63:0] stream;
  reg        found;

  // Search captured stream for the 16-bit word at any offset (MSB first)
  task search_stream(input [15:0] exp);
    integer o, j;
    reg [15:0] w;
    begin
      found = 0;
      for (o = 0; o <= NCAP-16; o = o + 1) begin
        for (j = 0; j < 16; j = j + 1) w[15-j] = stream[o+j];
        if (w === exp) found = 1;
      end
    end
  endtask

  task frame(input integer pre, input rd, input [4:0] pa, input [4:0] ra,
             input [15:0] d);
    integer i;
    begin
      stream = 64'hx;
      for (i = 0; i < pre; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);
      bit_out(rd ? 1 : 0); bit_out(rd ? 0 : 1);
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      if (rd) begin
        @(negedge mdc); host_oe = 0;   // release for turnaround
        for (i = 0; i < NCAP; i = i + 1) begin
          @(posedge mdc); #4;
          stream[i] = mdio;
        end
        @(negedge mdc);
        host_oe = 1; host_val = 1;
      end else begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end
      repeat (4) bit_out(1);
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

    // write terminal counts
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 0, 5'h09, 5'h13, 16'h1EAD);
    if (wr_cnt == 0) fail("write not asserted after full frame");
    if (rd_cnt != 0) fail("read asserted on write");
    if (reg_addr !== 5'h13) fail("write reg addr mismatch");
    if (reg_dout !== 16'h1EAD) fail("write data mismatch");

    // read terminal counts, several data values
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 1, 5'h09, 5'h07, 16'h0);
    if (rd_cnt == 0) fail("read not asserted");
    if (wr_cnt != 0) fail("write asserted on read");
    if (reg_addr !== 5'h07) fail("read reg addr mismatch");
    search_stream(reg_din);
    if (!found) fail("read data mismatch");

    reg_din = 16'h5A3C;
    frame(32, 1, 5'h09, 5'h08, 16'h0);
    search_stream(reg_din);
    if (!found) fail("read data mismatch (complement pattern)");

    reg_din = 16'hF00F;
    frame(32, 1, 5'h09, 5'h09, 16'h0);
    search_stream(reg_din);
    if (!found) fail("read data mismatch (third pattern)");
    reg_din = 16'hA5C3;

    // non matching phy
    rd_cnt = 0; wr_cnt = 0;
    frame(32, 0, 5'h0A, 5'h01, 16'hFFFF);
    frame(32, 1, 5'h0A, 5'h01, 16'h0);
    if (rd_cnt != 0 || wr_cnt != 0) fail("non-matching phy activity");

    // back-to-back frames
    for (k = 0; k < 3; k = k + 1) begin
      wr_cnt = 0;
      frame(32, 0, 5'h09, k + 1, 16'h1000 + k);
      if (wr_cnt == 0) fail("back-to-back write missed");
      if (reg_addr !== k + 1) fail("b2b addr");
      if (reg_dout !== 16'h1000 + k) fail("b2b data");
    end

    // aborted partial frame, idle, then valid frame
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
    search_stream(reg_din);
    if (!found) fail("read data after abort");

    $display("PASS: [REQ_FRAME_COUNTER]");
    $finish;
  end

  initial begin
    #8000000;
    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] timeout");
  end
endmodule

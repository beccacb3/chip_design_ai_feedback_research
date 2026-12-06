`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg mdio_drv, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s", msg); end
    end
  endtask

  task bit_tx(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task send_bits(input [31:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_tx(v[i]);
    end
  endtask

  task partial_frame;
    begin
      send_bits(32'hFFFFFFFF, 32);
      // start 01, read opcode 10, phy addr, reg addr
      send_bits({2'b01, 2'b10, 5'b00101, 5'b00011}, 14);
    end
  endtask

  task check_idle(input [255:0] msg);
    begin
      if (mdio !== 1'bz) fail(msg);
      if (reg_read !== 1'b0) fail(msg);
      if (reg_write !== 1'b0) fail(msg);
    end
  endtask

  task do_reset(input integer mode); // 0 release, 1 drive high, 2 drive low
    integer i;
    begin
      @(negedge mdc);
      reset = 1;
      if (mode == 0) mdio_en = 0;
      else begin mdio_en = 1; mdio_drv = (mode == 1); end
      repeat (4) @(negedge mdc);
      if (mode == 0) begin
        check_idle("outputs not idle during reset");
      end else begin
        if (reg_read !== 1'b0) fail("reg_read during reset");
        if (reg_write !== 1'b0) fail("reg_write during reset");
      end
      @(negedge mdc);
      reset = 0;
      mdio_en = 0;
      @(posedge mdc); #1;
      check_idle("outputs not idle after reset");
      // idle clocks with mdio high: no frame should start
      for (i = 0; i < 6; i = i+1) begin
        @(negedge mdc); mdio_en = 1; mdio_drv = 1;
        @(posedge mdc); #1;
        if (reg_read !== 1'b0) fail("reg_read after reset idle");
        if (reg_write !== 1'b0) fail("reg_write after reset idle");
      end
      @(negedge mdc); mdio_en = 0;
      #1;
      if (mdio !== 1'bz) fail("mdio not Z after reset idle");
    end
  endtask

  integer m;
  initial begin
    reset = 1; mdio_en = 0; mdio_drv = 0;
    dev_addr = 5'b00101; reg_din = 16'hA5C3;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    for (m = 0; m < 3; m = m+1) begin
      partial_frame;
      do_reset(m);
      // second reset mid-frame again after a new partial frame
      partial_frame;
      do_reset(m);
    end

    // reset in the middle of read data phase (DUT may drive mdio)
    send_bits(32'hFFFFFFFF, 32);
    send_bits({2'b01, 2'b10, 5'b00101, 5'b00001, 2'b10}, 16);
    repeat (5) @(negedge mdc);
    mdio_en = 0;
    reset = 1;
    repeat (3) @(negedge mdc);
    #1;
    if (mdio !== 1'bz) fail("mdio driven during reset in read phase");
    if (reg_read !== 1'b0) fail("reg_read set during reset in read phase");
    if (reg_write !== 1'b0) fail("reg_write set during reset in read phase");
    reset = 0;
    repeat (3) @(negedge mdc);
    check_idle("not idle after reset from read phase");

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PREAMBLE_DETECTION =====
module tb_REQ_PREAMBLE_DETECTION;
    reg __req_done = 1'b0;
  reg reset, mdc, mdio_r, drive;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drive ? mdio_r : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr, clr;
  initial begin seen_rd = 0; seen_wr = 0; end
  always @(posedge mdc or negedge mdc) begin
    if (reg_read === 1'b1) seen_rd = 1;
    if (reg_write === 1'b1) seen_wr = 1;
  end

  task bit_send(input b);
    begin
      @(negedge mdc);
      drive = 1; mdio_r = b;
    end
  endtask

  task send_frame(input integer npre, input [1:0] st, input [1:0] op,
                  input [4:0] pa, input [4:0] ra, input integer ndata);
    integer i;
    begin
      for (i = 0; i < npre; i = i + 1) bit_send(1);
      bit_send(st[1]); bit_send(st[0]);
      bit_send(op[1]); bit_send(op[0]);
      for (i = 4; i >= 0; i = i - 1) bit_send(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_send(ra[i]);
      for (i = 0; i < ndata; i = i + 1) begin
        if (i == 0) bit_send(1); else if (i == 1) bit_send(0); else bit_send(i[0]);
      end
    end
  endtask

  task idle_gap;
    integer i;
    begin
      for (i = 0; i < 4; i = i + 1) bit_send(1);
      @(negedge mdc); drive = 0;
      @(negedge mdc);
    end
  endtask

  task do_reset;
    begin
      @(negedge mdc); drive = 0; reset = 1;
      repeat (3) @(negedge mdc);
      reset = 0;
      @(negedge mdc);
    end
  endtask

  task expect_none(input [255:0] name);
    begin
      if (seen_rd || seen_wr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] unexpected op for %0s", name); end
    end
  endtask

  task expect_op(input [255:0] name);
    begin
      if (!(seen_rd || seen_wr))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] no op detected for %0s", name); end
    end
  endtask

  task clear; begin seen_rd = 0; seen_wr = 0; end endtask

  initial begin
    reset = 0; drive = 0; mdio_r = 1; dev_addr = 5'h09; reg_din = 16'hA5C3;
    repeat (2) @(negedge mdc);
    do_reset;
    clear;
    // idle: no ops
    repeat (5) @(negedge mdc);
    expect_none("idle");

    // valid write frame
    clear;
    send_frame(32, 2'b01, 2'b01, 5'h09, 5'h03, 18);
    idle_gap;
    expect_op("valid write");
    if (seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read asserted on write opcode"); end
    do_reset; clear;

    // valid read frame (stop driving after turnaround)
    send_frame(32, 2'b01, 2'b10, 5'h09, 5'h03, 0);
    @(negedge mdc); drive = 0;
    repeat (20) @(negedge mdc);
    expect_op("valid read");
    if (seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write asserted on read opcode"); end
    do_reset; clear;

    // interrupted preamble
    send_frame(16, 2'b00, 2'b00, 5'h00, 5'h00, 0);
    clear;
    send_frame(10, 2'b01, 2'b01, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("interrupted preamble");
    do_reset; clear;

    // invalid second start bit (00)
    send_frame(32, 2'b00, 2'b01, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("start 00");
    do_reset; clear;

    // invalid opcode 00
    send_frame(32, 2'b01, 2'b00, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("opcode 00");
    do_reset; clear;

    // invalid opcode 11
    send_frame(32, 2'b01, 2'b11, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("opcode 11");
    do_reset; clear;

    // address mismatch
    send_frame(32, 2'b01, 2'b01, 5'h14, 5'h03, 18);
    idle_gap;
    expect_none("addr mismatch");

    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PHY_ADDRESS_CAPTURE =====
module tb_REQ_PHY_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  tri1 mdio;
  reg mval, moe;
  assign mdio = moe ? mval : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  reg seen_r, seen_w;
  reg [4:0] addr_r, addr_w;

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // Fine-grained sampling of outputs
  always begin
    #10;
    if (reg_read === 1'b1) begin seen_r = 1; addr_r = reg_addr; end
    if (reg_write === 1'b1) begin seen_w = 1; addr_w = reg_addr; end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      moe = 1; mval = b;
    end
  endtask

  task frame(input [1:0] op, input [4:0] phy, input [4:0] ra);
    integer i;
    reg [15:0] d;
    begin
      d = 16'hA55A;
      for (i = 0; i < 4; i = i + 1) bit_out(1'b1); // idle high
      seen_r = 0; seen_w = 0;
      for (i = 0; i < 32; i = i + 1) bit_out(1'b1);
      bit_out(0); bit_out(1);
      bit_out(op[1]); bit_out(op[0]);
      for (i = 4; i >= 0; i = i - 1) bit_out(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      if (op == 2'b01) begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end else begin
        // read: master releases bus at turnaround
        @(negedge mdc); moe = 0;
        for (i = 0; i < 17; i = i + 1) @(negedge mdc);
      end
      @(negedge mdc); moe = 1; mval = 1;
      repeat (6) @(negedge mdc);
    end
  endtask

  task do_wr(input [4:0] phy, input [4:0] da, input [4:0] ra, input match);
    begin
      dev_addr = da;
      frame(2'b01, phy, ra);
      if (match) begin
        if (!seen_w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write match no reg_write phy=%0h", phy); end
        if (addr_w !== ra) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write reg_addr wrong"); end
      end else begin
        if (seen_w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write mismatch asserted reg_write phy=%0h dev=%0h", phy, da); end
      end
      if (seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_read asserted during write frame"); end
    end
  endtask

  task do_rd(input [4:0] phy, input [4:0] da, input [4:0] ra, input match);
    begin
      dev_addr = da;
      frame(2'b10, phy, ra);
      if (match) begin
        if (!seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read match no reg_read phy=%0h", phy); end
        if (addr_r !== ra) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read reg_addr wrong"); end
      end else begin
        if (seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read mismatch asserted reg_read phy=%0h dev=%0h", phy, da); end
      end
      if (seen_w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_write asserted during read frame"); end
    end
  endtask

  integer k;
  reg [4:0] kk;
  reg [4:0] flip;
  initial begin
    reset = 1; moe = 1; mval = 1; dev_addr = 0; reg_din = 16'h1234;
    seen_r = 0; seen_w = 0; addr_r = 0; addr_w = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (4) @(negedge mdc);
    // warm-up frame (not checked)
    dev_addr = 5'h1F;
    frame(2'b01, 5'h00, 5'h00);
    // zero and all-ones addresses
    do_wr(5'h00, 5'h00, 5'h03, 1);
    do_rd(5'h00, 5'h00, 5'h05, 1);
    do_wr(5'h1F, 5'h1F, 5'h1A, 1);
    do_rd(5'h1F, 5'h1F, 5'h11, 1);
    // mismatches
    do_wr(5'h00, 5'h1F, 5'h03, 0);
    do_rd(5'h1F, 5'h00, 5'h03, 0);
    do_wr(5'h15, 5'h0A, 5'h07, 0);
    do_rd(5'h0A, 5'h15, 5'h07, 0);
    // single-bit differences
    for (k = 0; k < 5; k = k + 1) begin
      flip = 5'h1 << k;
      do_wr(5'h09 ^ flip, 5'h09, 5'h0C, 0);
      do_rd(5'h12 ^ flip, 5'h12, 5'h0C, 0);
    end
    // matches across addresses
    for (k = 0; k < 32; k = k + 5) begin
      kk = k;
      do_wr(kk, kk, kk + 5'h1, 1);
      do_rd(kk, kk, kk + 5'h2, 1);
    end
    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #80000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_REG_ADDRESS_CAPTURE =====
module tb_REQ_REG_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg mdio_val, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = mdio_en ? mdio_val : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // drive a bit on falling edge, hold through rising edge
  task bitx(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_val = b;
      @(posedge mdc);
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) bitx(1);
      bitx(0); bitx(1);
      if (rd) begin bitx(1); bitx(0); end else begin bitx(0); bitx(1); end
      for (i = 4; i >= 0; i = i - 1) bitx(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bitx(ra[i]);
      // check right after capture
      #10;
      if (reg_addr !== ra)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr %h != %h after address phase (rd=%0d)", reg_addr, ra, rd); end
      if (rd) begin
        @(negedge mdc); mdio_en = 0;
        for (i = 0; i < 17; i = i + 1) @(posedge mdc);
      end else begin
        bitx(1); bitx(0);
        for (i = 15; i >= 0; i = i - 1) bitx(d[i]);
      end
      #10;
      @(negedge mdc);
      mdio_en = 0;
      #5;
      if (reg_addr !== ra)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr %h != %h at frame end (rd=%0d)", reg_addr, ra, rd); end
      // idle gap
      mdio_en = 1; mdio_val = 1;
      repeat (4) @(posedge mdc);
    end
  endtask

  integer k;
  reg [4:0] vals [0:5];
  initial begin
    mdio_en = 0; mdio_val = 1; reset = 1; dev_addr = 5'h09; reg_din = 16'hA5C3;
    vals[0] = 5'h00; vals[1] = 5'h0A; vals[2] = 5'h15; vals[3] = 5'h1F;
    vals[4] = 5'h01; vals[5] = 5'h10;
    repeat (4) @(posedge mdc);
    @(negedge mdc); reset = 0;
    repeat (2) @(posedge mdc);
    for (k = 0; k < 6; k = k + 1) begin
      frame(1, dev_addr, vals[k], 16'h0);
      frame(0, dev_addr, vals[k], 16'h1234 + k);
    end
    // walking one / zero
    for (k = 0; k < 5; k = k + 1) begin
      frame(1, dev_addr, 5'b1 << k, 16'h0);
      frame(0, dev_addr, ~(5'b1 << k), 16'hFFFF);
    end
    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg mdio_drv, mdio_en;
  tri1 mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // Continuous reg_read monitor (catches short pulses at any time)
  reg capture, rd_seen;
  initial begin capture = 0; rd_seen = 0; end
  always @(reg_read) if (capture && reg_read === 1'b1) rd_seen = 1;
  always @(posedge mdc or negedge mdc) if (capture && reg_read === 1'b1) rd_seen = 1;

  task mbit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  // op: 2'b10 read, others non-read; exp_drive: slave should respond with data
  // inv_ta: master drives 1 on the 2nd turnaround bit (checked only for no-crash/recovery)
  task frame(input [4:0] pa, input [4:0] ra, input [1:0] op, input [15:0] data,
             input exp_drive);
    integer i;
    begin
      reg_din = data;
      for (i = 0; i < 32; i = i + 1) mbit(1);
      mbit(0); mbit(1);
      capture = 1; rd_seen = 0;
      mbit(op[1]); mbit(op[0]);
      for (i = 4; i >= 0; i = i - 1) mbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) mbit(ra[i]);
      // turnaround bit 1: master releases
      @(negedge mdc); mdio_en = 0;
      // turnaround bit 2: slave drives 0 on a read
      @(negedge mdc);
      if (exp_drive) begin
        if (mdio !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] turnaround bit not driven low"); end
      end else begin
        if (mdio !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] slave drove line when it should not"); end
      end
      for (i = 15; i >= 0; i = i - 1) begin
        @(negedge mdc);
        if (exp_drive) begin
          if (mdio !== data[i]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] data bit %0d mismatch", i); end
        end else begin
          if (mdio !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver active when idle/mismatch"); end
        end
      end
      repeat (3) @(negedge mdc);
      capture = 0;
      if (exp_drive && !rd_seen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read never asserted"); end
      if (!exp_drive && rd_seen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted unexpectedly"); end
      if (mdio !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver not released after completion"); end
      mdio_en = 1; mdio_drv = 1;
      repeat (2) @(negedge mdc);
      if (reg_read !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read stuck after completion"); end
    end
  endtask

  integer k;
  reg [15:0] vals [0:5];
  initial begin
    vals[0] = 16'h0000; vals[1] = 16'hFFFF; vals[2] = 16'hA5C3;
    vals[3] = 16'h1234; vals[4] = 16'h8001; vals[5] = 16'h5A5A;
    mdio_en = 0; mdio_drv = 1; reset = 1; dev_addr = 5'h09; reg_din = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    mdio_en = 1; mdio_drv = 1;
    repeat (2) @(negedge mdc);
    if (mdio !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver enabled while idle"); end
    // reads of various data (zeros, ones, mixed)
    for (k = 0; k < 6; k = k + 1)
      frame(5'h09, 5'h05 + k, 2'b10, vals[k], 1);
    // opcode second bit differs (11): no read
    frame(5'h09, 5'h03, 2'b11, 16'hFFFF, 0);
    // write opcode (01): no read drive
    frame(5'h09, 5'h03, 2'b01, 16'hFFFF, 0);
    // address mismatch
    frame(5'h0A, 5'h03, 2'b10, 16'hFFFF, 0);
    // read still works after the above
    frame(5'h09, 5'h1F, 2'b10, 16'hC3A5, 1);
    $display("PASS: [REQ_READ_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #3000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
  reg reset, mdc, mdio_drv, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  tri1 mdio;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg        watch;
  reg        saw_write;
  reg [15:0] last_dout;
  reg [4:0]  last_addr;

  // Continuous monitor: sample at both clock edges (+20ns)
  always @(mdc) begin
    #20;
    if (watch && reg_write === 1'b1) begin
      saw_write = 1;
      last_dout = reg_dout;
      last_addr = reg_addr;
    end
  end

  task bitx(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task do_reset;
    begin
      mdio_en = 0;
      @(negedge mdc);
      reset = 1;
      repeat (4) @(negedge mdc);
      reset = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  // check_mode: 0 = must write, 1 = must not write, 2 = observe only
  task frame(input [4:0] pa, input [4:0] ra, input [1:0] ta,
             input [15:0] d, input integer check_mode);
    integer i;
    begin
      do_reset;
      saw_write = 0; last_dout = 16'h0; last_addr = 5'h0;
      watch = 1;
      for (i = 0; i < 32; i = i + 1) bitx(1);
      bitx(0); bitx(1);            // start 01
      bitx(0); bitx(1);            // opcode 01 (write)
      for (i = 4; i >= 0; i = i - 1) bitx(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bitx(ra[i]);
      bitx(ta[1]);
      bitx(ta[0]);
      for (i = 15; i >= 0; i = i - 1) begin
        bitx(d[i]);
        @(posedge mdc); #20;
        if (mdio !== d[i])
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] slave drove mdio during write (bit %0d)", i); end
      end
      @(negedge mdc);
      mdio_en = 0;
      repeat (40) @(posedge mdc);
      #30;
      watch = 0;
      if (check_mode == 0) begin
        if (!saw_write)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for data %h", d); end
        if (last_dout !== d)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout %h expected %h", last_dout, d); end
        if (last_addr !== ra)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr %h expected %h", last_addr, ra); end
      end else if (check_mode == 1) begin
        if (saw_write)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected reg_write"); end
      end
      repeat (2) @(negedge mdc);
    end
  endtask

  integer k;
  reg [15:0] pats [0:7];

  initial begin
    mdio_en = 0; mdio_drv = 1; watch = 0; saw_write = 0;
    last_dout = 0; last_addr = 0;
    dev_addr = 5'h05; reg_din = 16'hA5A5; reset = 1;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5C3;
    pats[3] = 16'h1234; pats[4] = 16'h8001; pats[5] = 16'h0F0F;
    pats[6] = 16'h5555; pats[7] = 16'hAAAA;
    for (k = 0; k < 8; k = k + 1)
      frame(5'h05, 5'h0A + k, 2'b10, pats[k], 0);

    // invalid turnaround bits: observational only (spec does not define reaction)
    frame(5'h05, 5'h03, 2'b00, 16'hBEEF, 2);
    frame(5'h05, 5'h03, 2'b11, 16'hBEEF, 2);
    frame(5'h05, 5'h03, 2'b01, 16'hBEEF, 2);

    // wrong device address: frame ignored
    frame(5'h06, 5'h03, 2'b10, 16'hCAFE, 1);

    // valid write still works afterwards
    frame(5'h05, 5'h1F, 2'b10, 16'h55AA, 0);

    $display("PASS: [REQ_WRITE_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ADDRESS_MISMATCH_IGNORE =====
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg o, oe;
  tri1 mdio;
  assign mdio = oe ? o : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  reg [15:0] exp_dout;
  reg saw_drive;
  reg mon_en;
  integer wr_cnt, rd_cnt;
  reg [4:0] addr_at_wr, addr_at_rd;

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task fail(input string msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s", msg); end
    end
  endtask

  // Glitch-sensitive monitors for read/write strobes
  always @(posedge reg_write) if (mon_en) begin
    wr_cnt = wr_cnt + 1; addr_at_wr = reg_addr;
  end
  always @(posedge reg_read) if (mon_en) begin
    rd_cnt = rd_cnt + 1; addr_at_rd = reg_addr;
  end

  // Drive on falling edge, sample after rising edge
  task bit_m(input b, input drive);
    begin
      @(negedge mdc);
      oe = drive; o = b;
      @(posedge mdc);
      #10;
      if (!drive && mdio !== 1'b1) saw_drive = 1;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) bit_m(1, 1);
      bit_m(0, 1); bit_m(1, 1);
      if (rd) begin bit_m(1, 1); bit_m(0, 1); end
      else begin bit_m(0, 1); bit_m(1, 1); end
      for (i = 4; i >= 0; i = i - 1) bit_m(pa[i], 1);
      for (i = 4; i >= 0; i = i - 1) bit_m(ra[i], 1);
      if (rd) begin
        bit_m(1, 0); bit_m(0, 0);
        for (i = 0; i < 16; i = i + 1) bit_m(1, 0);
      end else begin
        bit_m(1, 1); bit_m(0, 1);
        for (i = 15; i >= 0; i = i - 1) bit_m(d[i], 1);
      end
      for (i = 0; i < 6; i = i + 1) bit_m(1, 0);
    end
  endtask

  task run_mismatch(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      wr_cnt = 0; rd_cnt = 0; saw_drive = 0; mon_en = 1;
      frame(rd, pa, ra, d);
      mon_en = 0;
      if (wr_cnt != 0) fail("reg_write asserted on address mismatch");
      if (rd_cnt != 0) fail("reg_read asserted on address mismatch");
      if (saw_drive) fail("mdio driven by slave on address mismatch");
      if (reg_dout !== exp_dout) fail("reg_dout captured data on mismatch");
      if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after mismatch");
    end
  endtask

  task run_match_write(input [4:0] ra, input [15:0] d);
    begin
      wr_cnt = 0; rd_cnt = 0; mon_en = 1;
      frame(0, dev_addr, ra, d);
      mon_en = 0;
      if (wr_cnt < 1) fail("matching write did not assert reg_write");
      if (rd_cnt != 0) fail("matching write asserted reg_read");
      if (addr_at_wr !== ra) fail("matching write reg_addr wrong");
      if (reg_dout !== d) fail("matching write data not captured");
      exp_dout = d;
    end
  endtask

  task run_match_read(input [4:0] ra);
    begin
      wr_cnt = 0; rd_cnt = 0; saw_drive = 0; mon_en = 1;
      frame(1, dev_addr, ra, 16'h0000);
      mon_en = 0;
      if (rd_cnt < 1) fail("matching read did not assert reg_read");
      if (wr_cnt != 0) fail("matching read asserted reg_write");
      if (addr_at_rd !== ra) fail("matching read reg_addr wrong");
      if (!saw_drive) fail("matching read did not drive mdio");
      if (reg_dout !== exp_dout) fail("matching read changed reg_dout");
    end
  endtask

  integer k;
  reg [4:0] pa;
  initial begin
    mon_en = 0; wr_cnt = 0; rd_cnt = 0; saw_drive = 0;
    addr_at_wr = 0; addr_at_rd = 0;
    reset = 1; oe = 0; o = 1; dev_addr = 5'h05; reg_din = 16'h0000;
    repeat (4) @(posedge mdc);
    #10 reset = 0;
    repeat (2) @(posedge mdc);
    #10;
    if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after reset");

    // Establish known reg_dout via legal matching write
    run_match_write(5'h09, 16'h5A5A);

    // Basic mismatches
    run_mismatch(1, 5'h0A, 5'h03, 16'h0000);
    run_mismatch(0, 5'h0A, 5'h07, 16'hBEEF);

    // Recovery: matching frames after mismatch
    run_match_read(5'h0C);
    run_match_write(5'h0D, 16'h1234);

    // Single-bit differences
    for (k = 0; k < 5; k = k + 1) begin
      pa = 5'h05 ^ (5'h1 << k);
      run_mismatch(1, pa, 5'h11, 16'h0000);
      run_mismatch(0, pa, 5'h12, 16'hA5C3);
    end

    // Sweep all mismatching addresses, incl. same reg addr as a match would use
    for (k = 0; k < 32; k = k + 1) begin
      pa = k[4:0];
      if (pa != dev_addr) begin
        run_mismatch(1, pa, 5'h0D, 16'h0000);
        run_mismatch(0, pa, 5'h0D, ~exp_dout);
      end
    end

    // Interleave: match, mismatch, match
    run_match_write(5'h02, 16'hC0DE);
    run_mismatch(0, 5'h1F, 5'h02, 16'hFFFF);
    run_mismatch(1, 5'h00, 5'h02, 16'h0000);
    run_match_read(5'h02);
    run_match_write(5'h03, 16'h0F0F);

    // Change dev_addr: former match now mismatches
    dev_addr = 5'h1A;
    run_mismatch(0, 5'h05, 5'h04, 16'h7777);
    run_mismatch(1, 5'h05, 5'h04, 16'h0000);
    run_match_write(5'h04, 16'h7777);
    run_mismatch(0, 5'h1B, 5'h04, 16'h1111);

    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_PREAMBLE_DETECTION u_REQ_PREAMBLE_DETECTION();
    tb_REQ_PHY_ADDRESS_CAPTURE u_REQ_PHY_ADDRESS_CAPTURE();
    tb_REQ_REG_ADDRESS_CAPTURE u_REQ_REG_ADDRESS_CAPTURE();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_ADDRESS_MISMATCH_IGNORE u_REQ_ADDRESS_MISMATCH_IGNORE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_PREAMBLE_DETECTION.__req_done && u_REQ_PHY_ADDRESS_CAPTURE.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_ADDRESS_MISMATCH_IGNORE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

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

  integer errs;
  reg [15:0] dout_before;
  reg saw_rw;
  reg saw_drive;

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %0s", msg); end
    end
  endtask

  // drive one bit on falling edge, check on following rising edge
  task bit_m(input b, input drive);
    begin
      @(negedge mdc);
      oe = drive; o = b;
      @(posedge mdc);
      #10;
      if (reg_read !== 1'b0 && reg_read !== 1'bx) saw_rw = 1;
      if (reg_write !== 1'b0 && reg_write !== 1'bx) saw_rw = 1;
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
        for (i = 0; i < 16; i = i + 1) begin
          bit_m(1, 0);
          if (mdio !== 1'b1) saw_drive = 1;
        end
      end else begin
        bit_m(1, 1); bit_m(0, 1);
        for (i = 15; i >= 0; i = i - 1) bit_m(d[i], 1);
      end
      for (i = 0; i < 6; i = i + 1) bit_m(1, 0);
    end
  endtask

  task run_mismatch(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      saw_rw = 0; saw_drive = 0;
      dout_before = reg_dout;
      frame(rd, pa, ra, d);
      if (saw_rw) fail("read/write asserted on mismatch");
      if (saw_drive) fail("mdio driven on mismatch read");
      if (reg_dout !== dout_before) fail("reg_dout changed on mismatch");
      if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after mismatch");
    end
  endtask

  integer k;
  initial begin
    reset = 1; oe = 0; o = 1; dev_addr = 5'h05; reg_din = 16'h0000;
    repeat (4) @(posedge mdc);
    #10 reset = 0;
    repeat (2) @(posedge mdc);
    #10;
    if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after reset");

    // mismatched read
    run_mismatch(1, 5'h0A, 5'h03, 16'h0000);
    // mismatched write
    run_mismatch(0, 5'h0A, 5'h07, 16'hBEEF);
    // single-bit differences
    for (k = 0; k < 5; k = k + 1) begin
      run_mismatch(1, 5'h05 ^ (5'h1 << k), 5'h11, 16'h0000);
      run_mismatch(0, 5'h05 ^ (5'h1 << k), 5'h12, 16'hA5C3);
    end

    // positive control: matching write must assert reg_write
    saw_rw = 0;
    frame(0, 5'h05, 5'h09, 16'h1234);
    if (!saw_rw && reg_dout !== 16'h1234)
      fail("matching frame produced no activity (stimulus ineffective)");

    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_PREAMBLE_DETECTION u_REQ_PREAMBLE_DETECTION();
    tb_REQ_REG_ADDRESS_CAPTURE u_REQ_REG_ADDRESS_CAPTURE();
    tb_REQ_ADDRESS_MISMATCH_IGNORE u_REQ_ADDRESS_MISMATCH_IGNORE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_PREAMBLE_DETECTION.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done && u_REQ_ADDRESS_MISMATCH_IGNORE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

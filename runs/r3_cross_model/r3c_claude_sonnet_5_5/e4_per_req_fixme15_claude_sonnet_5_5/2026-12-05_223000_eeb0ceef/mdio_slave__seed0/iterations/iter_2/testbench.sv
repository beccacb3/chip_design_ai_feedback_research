`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg mdio_drv, mdio_oe;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  assign mdio = mdio_oe ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task automatic bit_send(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_drv = b;
    end
  endtask

  task automatic check_idle(input [255:0] tag);
    begin
      if (reg_read !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_read not deasserted"); end
      if (reg_write !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_write not deasserted"); end
    end
  endtask

  task automatic check_released;
    begin
      mdio_oe = 0;
      #1;
      if (mdio !== 1'bz) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z after reset"); end
    end
  endtask

  // mode: 0 plain, 1 mdio high, 2 mdio low
  task automatic do_scn(input integer mode);
    integer i;
    begin
      // partial frame: preamble, start, read opcode, matching phy addr
      for (i = 0; i < 32; i = i + 1) bit_send(1);
      bit_send(0); bit_send(1); bit_send(1); bit_send(0);
      for (i = 0; i < 5; i = i + 1) bit_send(dev_addr[4-i]);
      for (i = 0; i < 3; i = i + 1) bit_send(i[0]);
      // assert reset on negedge
      @(negedge mdc);
      reset = 1;
      if (mode == 1) begin mdio_oe = 1; mdio_drv = 1; end
      else if (mode == 2) begin mdio_oe = 1; mdio_drv = 0; end
      else mdio_oe = 0;
      for (i = 0; i < 4; i = i + 1) begin
        @(posedge mdc); #5;
        check_idle("rst");
        if (mdio !== ((mode == 1) ? 1'b1 : (mode == 2) ? 1'b0 : 1'bz))
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mdio driven by slave during reset"); end
      end
      @(negedge mdc);
      reset = 0;
      mdio_oe = 0;
      #1;
      check_released;
      check_idle("post");
      // idle ones must not start any operation
      for (i = 0; i < 40; i = i + 1) begin
        bit_send(1);
        @(posedge mdc); #5;
        check_idle("idle");
      end
      check_released;
    end
  endtask

  initial begin
    reset = 1; mdio_oe = 0; mdio_drv = 0;
    dev_addr = 5'h05; reg_din = 16'hA5C3;
    repeat (3) @(posedge mdc);
    @(negedge mdc);
    reset = 0;
    do_scn(0);
    do_scn(1);
    do_scn(2);
    // reset applied again from idle: stays idle
    @(negedge mdc); reset = 1;
    repeat (3) begin @(posedge mdc); #5; check_idle("r"); end
    @(negedge mdc); reset = 0;
    check_released;
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PREAMBLE_DETECTION =====
module tb_REQ_PREAMBLE_DETECTION;
    reg __req_done = 1'b0;
  reg reset = 1, mdc = 0;
  reg mdio_drv = 1, mdio_en = 1;
  wire mdio;
  assign mdio = mdio_en ? mdio_drv : 1'bz;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'hA5C3;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  integer seen_r, seen_w;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #5 mdc = ~mdc;

  always @(posedge mdc) begin
    #1;
    if (reg_read === 1'b1) seen_r = seen_r + 1;
    if (reg_write === 1'b1) seen_w = seen_w + 1;
  end

  task bit_send(input b);
    begin
      @(negedge mdc);
      mdio_drv = b;
    end
  endtask

  task do_reset;
    begin
      mdio_en = 1; mdio_drv = 1;
      @(negedge mdc); reset = 1;
      @(negedge mdc); @(negedge mdc);
      reset = 0;
    end
  endtask

  // npre ones, start s1 s0, opcode o1 o0, addresses, TA, data
  task frame(input integer npre, input s1, input s0, input o1, input o0,
             input [4:0] phy, input [4:0] rg);
    integer i;
    begin
      do_reset;
      seen_r = 0; seen_w = 0;
      for (i = 0; i < npre; i = i + 1) bit_send(1);
      bit_send(s1); bit_send(s0); bit_send(o1); bit_send(o0);
      for (i = 4; i >= 0; i = i - 1) bit_send(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bit_send(rg[i]);
      if (o1 == 1'b0 && o0 == 1'b1) begin
        bit_send(1); bit_send(0);
        for (i = 15; i >= 0; i = i - 1) bit_send(i[0]);
      end else begin
        bit_send(1);
        mdio_en = 0;
        for (i = 0; i < 17; i = i + 1) @(negedge mdc);
      end
      mdio_en = 1;
      for (i = 0; i < 4; i = i + 1) bit_send(1);
    end
  endtask

  task expect_op(input rd);
    begin
      if (rd) begin
        if (seen_r == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read not detected after valid preamble"); end
        if (seen_w != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] spurious write on read frame"); end
      end else begin
        if (seen_w == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write not detected after valid preamble"); end
        if (seen_r != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] spurious read on write frame"); end
      end
    end
  endtask

  task expect_none(input [255:0] what);
    begin
      if (seen_r != 0 || seen_w != 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] operation despite invalid frame"); end
    end
  endtask

  initial begin
    seen_r = 0; seen_w = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    // valid read: preamble, start 01, opcode 10
    frame(32, 0, 1, 1, 0, 5'h09, 5'h03);
    expect_op(1);
    // valid write: opcode 01
    frame(32, 0, 1, 0, 1, 5'h09, 5'h05);
    expect_op(0);
    // invalid second start bit (00 and 11)
    frame(32, 0, 0, 1, 0, 5'h09, 5'h03);
    expect_none("start00");
    frame(32, 1, 1, 1, 0, 5'h09, 5'h03);
    expect_none("start11");
    // start first bit one, second one -> no start
    frame(32, 1, 0, 0, 1, 5'h09, 5'h03);
    expect_none("start10");
    // invalid opcodes
    frame(32, 0, 1, 0, 0, 5'h09, 5'h03);
    expect_none("op00");
    frame(32, 0, 1, 1, 1, 5'h09, 5'h03);
    expect_none("op11");
    // address mismatch
    frame(32, 0, 1, 1, 0, 5'h0A, 5'h03);
    expect_none("addrmismatch");
    frame(32, 0, 1, 0, 1, 5'h0A, 5'h03);
    expect_none("addrmismatch w");
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #5000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_REG_ADDRESS_CAPTURE =====
module tb_REQ_REG_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
  reg reset = 1, mdc = 0, drv = 0, mdio_o = 1;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'hA5C3;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drv ? mdio_o : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #50 mdc = ~mdc;

  task bitw(input b);
    begin
      @(negedge mdc);
      drv = 1; mdio_o = b;
    end
  endtask

  task chk(input [4:0] exp, input [255:0] what);
    begin
      if (reg_addr !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr=%h expected %h (%0s)", reg_addr, exp, what); end
    end
  endtask

  task frame(input rd, input [4:0] phy, input [4:0] ra);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) bitw(1);
      bitw(0); bitw(1);
      if (rd) begin bitw(1); bitw(0); end else begin bitw(0); bitw(1); end
      for (i = 4; i >= 0; i = i - 1) bitw(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bitw(ra[i]);
      // after the last address bit is clocked in
      @(posedge mdc); #10;
      // TA
      if (rd) begin
        @(negedge mdc); drv = 0;
        @(negedge mdc);
      end else begin
        bitw(1); bitw(0);
      end
      @(posedge mdc); #10;
      chk(ra, "after TA");
      for (i = 0; i < 16; i = i + 1) begin
        if (rd) @(negedge mdc);
        else bitw(i[0]);
      end
      @(posedge mdc); #10;
      chk(ra, "after data");
      @(negedge mdc); drv = 0;
    end
  endtask

  integer k;
  reg [4:0] vals [0:7];
  initial begin
    vals[0]=5'h00; vals[1]=5'h1F; vals[2]=5'h0A; vals[3]=5'h15;
    vals[4]=5'h01; vals[5]=5'h10; vals[6]=5'h0F; vals[7]=5'h13;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    // writes then reads, covering min, intermediate, max
    for (k = 0; k < 8; k = k + 1) begin
      frame(0, dev_addr, vals[k]);
      repeat (4) begin @(negedge mdc); drv = 1; mdio_o = 1; end
      frame(1, dev_addr, vals[k]);
      repeat (4) begin @(negedge mdc); drv = 1; mdio_o = 1; end
    end
    // zero address after nonzero address (shift of zeros)
    frame(0, dev_addr, 5'h1F);
    frame(0, dev_addr, 5'h00);
    frame(1, dev_addr, 5'h1F);
    frame(1, dev_addr, 5'h00);
    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #5000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
  reg reset = 1, mdc = 0;
  reg mdio_o = 1, mdio_en = 0;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'h0;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = mdio_en ? mdio_o : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #10 mdc = ~mdc;

  integer wr_seen;
  reg [15:0] dout_seen;
  reg [4:0] addr_seen;
  reg rd_seen;
  always @(posedge mdc) begin
    #1;
    if (reg_write === 1'b1) begin
      wr_seen = wr_seen + 1;
      dout_seen = reg_dout;
      addr_seen = reg_addr;
    end
    if (reg_read === 1'b1) rd_seen = 1;
  end

  task fail(input [255:0] m);
    begin begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %0s", m); end end
  endtask

  task sendbit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_o = b;
    end
  endtask

  task frame(input [4:0] pa, input [4:0] ra, input t1, input t2, input [15:0] d);
    integer i;
    begin
      wr_seen = 0; rd_seen = 0;
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1);
      sendbit(0); sendbit(1);
      for (i = 4; i >= 0; i = i - 1) sendbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(ra[i]);
      sendbit(t1); sendbit(t2);
      for (i = 15; i >= 0; i = i - 1) sendbit(d[i]);
      @(negedge mdc);
      mdio_en = 0;
      repeat (4) @(negedge mdc);
    end
  endtask

  task good(input [4:0] ra, input [15:0] d);
    begin
      frame(dev_addr, ra, 1'b1, 1'b0, d);
      if (wr_seen == 0) fail("reg_write not asserted");
      if (dout_seen !== d) fail("reg_dout mismatch");
      if (addr_seen !== ra) fail("reg_addr mismatch");
      if (rd_seen) fail("reg_read asserted on write");
    end
  endtask

  initial begin
    wr_seen = 0; rd_seen = 0; dout_seen = 0; addr_seen = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    good(5'h03, 16'h0000);
    good(5'h1F, 16'hFFFF);
    good(5'h0A, 16'hA5C3);
    good(5'h11, 16'h1234);
    good(5'h00, 16'h8001);
    // driver disabled during write data phase
    begin : drv
      integer i;
      wr_seen = 0;
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1); sendbit(0); sendbit(1);
      for (i = 4; i >= 0; i = i - 1) sendbit(dev_addr[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(5'h05 >> i);
      sendbit(1); sendbit(0);
      @(negedge mdc);
      mdio_en = 0;
      repeat (4) begin
        @(posedge mdc); #2;
        if (mdio !== 1'bz) fail("slave drives mdio during write");
      end
      repeat (20) @(negedge mdc);
    end
    // invalid first turnaround bit
    frame(dev_addr, 5'h07, 1'b0, 1'b0, 16'hBEEF);
    if (wr_seen != 0) fail("write accepted with bad TA bit 1");
    // invalid second turnaround bit
    frame(dev_addr, 5'h07, 1'b1, 1'b1, 16'hBEEF);
    if (wr_seen != 0) fail("write accepted with bad TA bit 2");
    // wrong PHY address
    frame(5'h12, 5'h07, 1'b1, 1'b0, 16'hCAFE);
    if (wr_seen != 0) fail("write to wrong address");
    // recovery
    good(5'h02, 16'h5A5A);
    $display("PASS: [REQ_WRITE_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ADDRESS_MISMATCH_IGNORE =====
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
    reg __req_done = 1'b0;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'h06;
  reg [15:0] reg_din = 16'hBEEF;
  reg mdio_o = 1, mdio_oe = 0;
  wire mdio = mdio_oe ? mdio_o : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  integer bad_rw;
  reg [15:0] dout_before;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #5 mdc = ~mdc;

  always @(negedge mdc) if (!reset && bad_rw == 1) begin
    if (reg_read !== 1'b0 && reg_read !== 1'bx) begin end
  end

  task fail(input [255:0] m);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %0s", m); end
    end
  endtask

  // check strobes low (monitored flag)
  reg monitor = 0;
  always @(posedge mdc) if (monitor) begin
    #2;
    if (reg_read === 1'b1) fail("reg_read asserted on mismatch");
    if (reg_write === 1'b1) fail("reg_write asserted on mismatch");
  end

  task sendbit(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_o = b;
    end
  endtask

  task frame(input [1:0] op, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1);
      sendbit(op[1]); sendbit(op[0]);
      for (i = 4; i >= 0; i = i - 1) sendbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(ra[i]);
      if (op == 2'b01) begin
        sendbit(1); sendbit(0);
        for (i = 15; i >= 0; i = i - 1) sendbit(d[i]);
      end else begin
        // read: master releases the bus
        @(negedge mdc); mdio_oe = 0;
        @(negedge mdc);
        for (i = 15; i >= 0; i = i - 1) begin
          @(negedge mdc);
          #1;
          if (mdio !== 1'bz) fail("mdio driven on mismatched read");
        end
      end
      @(negedge mdc); mdio_oe = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  integer k;
  initial begin
    bad_rw = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    // mismatch write
    dout_before = reg_dout;
    monitor = 1;
    frame(2'b01, 5'h09, 5'h03, 16'hA5C3);
    monitor = 0;
    if (reg_dout !== dout_before && dout_before !== 16'hxxxx)
      fail("reg_dout captured on mismatched write");

    // mismatch read
    monitor = 1;
    frame(2'b10, 5'h11, 5'h04, 16'h0);
    monitor = 0;

    // several other mismatching addresses (write)
    for (k = 0; k < 32; k = k + 7) begin
      if (k[4:0] != dev_addr) begin
        monitor = 1;
        frame(2'b01, k[4:0], 5'h1F, 16'hFFFF);
        monitor = 0;
        if (reg_dout === 16'hFFFF) fail("data captured on mismatch");
      end
    end

    // recovery: matching write must work
    begin : rec
      reg seen;
      seen = 0;
      fork
        begin : mon
          repeat (120) begin
            @(posedge mdc); #2;
            if (reg_write === 1'b1) seen = 1;
          end
        end
        frame(2'b01, dev_addr, 5'h05, 16'h1234);
      join
      if (!seen) fail("no reg_write on matching frame after mismatch");
      if (reg_dout !== 16'h1234) fail("matching write data not captured after mismatch");
      if (reg_addr !== 5'h05) fail("reg_addr wrong after matching frame");
    end

    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FRAME_COUNTER =====
module tb_REQ_FRAME_COUNTER;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  reg mdio_drv, mdio_oe;
  assign mdio = mdio_oe ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_w, seen_r;
  reg [15:0] rd_bits;
  reg [4:0] seen_addr;
  reg [15:0] seen_dout;

  always @(posedge mdc) begin
    if (reg_write) begin seen_w = 1; seen_addr = reg_addr; seen_dout = reg_dout; end
    if (reg_read) begin seen_r = 1; seen_addr = reg_addr; end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_drv = b;
    end
  endtask

  task frame(input rd, input [4:0] phy, input [4:0] rg, input [15:0] d);
    integer i;
    begin
      seen_w = 0; seen_r = 0;
      for (i = 0; i < 32; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);
      if (rd) begin bit_out(1); bit_out(0); end
      else begin bit_out(0); bit_out(1); end
      for (i = 4; i >= 0; i = i - 1) bit_out(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(rg[i]);
      if (rd) begin
        bit_out(1'b1);
        @(negedge mdc); mdio_oe = 0;
        rd_bits = 0;
        for (i = 0; i < 16; i = i + 1) begin
          @(posedge mdc); #10;
          rd_bits = {rd_bits[14:0], mdio};
        end
      end else begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end
      @(negedge mdc); mdio_oe = 0;
      repeat (4) @(negedge mdc);
    end
  endtask

  initial begin
    mdio_oe = 0; mdio_drv = 0; reset = 1; dev_addr = 5'h09;
    reg_din = 16'hA5C3; seen_w = 0; seen_r = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (4) @(negedge mdc);
    // counter disabled while idle
    if (reg_read !== 1'b0 || reg_write !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] strobes active while idle"); end
    // write frame
    frame(0, 5'h09, 5'h15, 16'h1234);
    if (!seen_w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no write strobe at terminal count"); end
    if (seen_addr !== 5'h15) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write reg addr wrong"); end
    if (seen_dout !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write data wrong"); end
    if (seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected read in write frame"); end
    // read frame
    frame(1, 5'h09, 5'h0A, 16'h0);
    if (!seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no read strobe at terminal count"); end
    if (seen_addr !== 5'h0A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read reg addr wrong"); end
    if (seen_w) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected write in read frame"); end
    // mismatched phy: counter returns to idle, no strobes
    frame(0, 5'h12, 5'h03, 16'hBEEF);
    if (seen_w || seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] strobe on PHY mismatch"); end
    frame(1, 5'h12, 5'h03, 16'h0);
    if (seen_w || seen_r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] strobe on PHY mismatch read"); end
    // recovery: counter reset, next frames work
    frame(0, 5'h09, 5'h1F, 16'hCAFE);
    if (!seen_w || seen_addr !== 5'h1F || seen_dout !== 16'hCAFE)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write after error frame failed"); end
    frame(1, 5'h09, 5'h01, 16'h0);
    if (!seen_r || seen_addr !== 5'h01)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read after write failed"); end
    $display("PASS: [REQ_FRAME_COUNTER]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_PREAMBLE_DETECTION u_REQ_PREAMBLE_DETECTION();
    tb_REQ_REG_ADDRESS_CAPTURE u_REQ_REG_ADDRESS_CAPTURE();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_ADDRESS_MISMATCH_IGNORE u_REQ_ADDRESS_MISMATCH_IGNORE();
    tb_REQ_FRAME_COUNTER u_REQ_FRAME_COUNTER();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_PREAMBLE_DETECTION.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_ADDRESS_MISMATCH_IGNORE.__req_done && u_REQ_FRAME_COUNTER.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

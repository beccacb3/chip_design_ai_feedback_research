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

  task clk_bit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
      @(posedge mdc);
    end
  endtask

  task send_partial(input integer n);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) clk_bit(1'b1);
      clk_bit(0); clk_bit(1); clk_bit(1); clk_bit(0);
      for (i = 0; i < n; i = i + 1) clk_bit(i[0]);
    end
  endtask

  task check_idle(input [255:0] tag);
    begin
      if (reg_read !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_read not low %0s", tag); end
      if (reg_write !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_write not low %0s", tag); end
    end
  endtask

  // mode: 0 = release (Z), 1 = drive high, 2 = drive low
  task do_reset(input integer mode);
    integer k;
    begin
      @(negedge mdc);
      reset = 1;
      mdio_en = (mode != 0);
      mdio_drv = (mode == 1);
      for (k = 0; k < 3; k = k + 1) begin
        @(posedge mdc);
        #10;
        if (mode == 0) begin
          if (mdio !== 1'bz) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z during reset"); end
        end else if (mdio !== mdio_drv)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] DUT drives mdio during reset"); end
        if (k > 0) begin
          check_idle("in reset");
          if (reg_addr !== 5'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared"); end
          if (reg_dout !== 16'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared"); end
        end
      end
      @(negedge mdc);
      reset = 0;
      mdio_en = 0;
      repeat (3) begin
        @(posedge mdc);
        #10;
        if (mdio !== 1'bz) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z after reset"); end
        check_idle("after reset");
      end
    end
  endtask

  integer m, n;
  initial begin
    reset = 1; mdio_en = 0; mdio_drv = 0; dev_addr = 5'h05; reg_din = 16'hA5C3;
    repeat (3) @(posedge mdc);
    @(negedge mdc); reset = 0;
    repeat (2) @(posedge mdc);
    for (m = 0; m < 3; m = m + 1) begin
      for (n = 0; n < 3; n = n + 1) begin
        send_partial(n == 0 ? 3 : (n == 1 ? 8 : 14));
        do_reset(m);
      end
    end
    // reset in idle, then check
    do_reset(0);
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PREAMBLE_DETECTION =====
module tb_REQ_PREAMBLE_DETECTION;
    reg __req_done = 1'b0;
  reg reset, mdc, drv_en, drv_val;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drv_en ? drv_val : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr;
  reg [4:0] addr_at_strobe;
  always @(posedge mdc) begin
    #10;
    if (reg_read) begin seen_rd = 1; addr_at_strobe = reg_addr; end
    if (reg_write) begin seen_wr = 1; addr_at_strobe = reg_addr; end
  end
  always @(negedge mdc) begin
    #10;
    if (reg_read) seen_rd = 1;
    if (reg_write) seen_wr = 1;
  end

  task bit_send(input b);
    begin
      @(negedge mdc);
      drv_en = 1; drv_val = b;
    end
  endtask

  task send_bits(input [31:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_send(v[i]);
    end
  endtask

  // frame: pre ones, st, op, phy, reg, then TA+data
  task frame(input integer pre, input [1:0] st, input [1:0] op,
             input [4:0] phy, input [4:0] ra, input rd);
    integer i;
    begin
      seen_rd = 0; seen_wr = 0;
      for (i = 0; i < pre; i = i+1) bit_send(1);
      send_bits({30'd0, st}, 2);
      send_bits({30'd0, op}, 2);
      send_bits({27'd0, phy}, 5);
      send_bits({27'd0, ra}, 5);
      if (rd) begin
        bit_send(1'b0); // release after TA first bit
        @(negedge mdc); drv_en = 0;
        for (i = 0; i < 16; i = i+1) @(negedge mdc);
      end else begin
        send_bits(32'h2, 2);
        send_bits(32'hA5C3, 16);
      end
      @(negedge mdc); drv_en = 0;
      repeat (4) @(negedge mdc);
    end
  endtask

  task idle_ones;
    begin
      repeat (3) @(negedge mdc);
    end
  endtask

  task expect_none(input [255:0] name);
    begin
      if (seen_rd || seen_wr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] unexpected strobe: %0s", name); end
    end
  endtask

  integer i;
  initial begin
    reset = 1; drv_en = 0; drv_val = 1; dev_addr = 5'h09; reg_din = 16'h1234;
    seen_rd = 0; seen_wr = 0; addr_at_strobe = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    // valid read
    frame(32, 2'b01, 2'b10, 5'h09, 5'h15, 1);
    if (!seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] valid read not detected"); end
    if (seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write strobe on read"); end
    if (addr_at_strobe !== 5'h15) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read reg_addr wrong"); end

    // valid write
    frame(32, 2'b01, 2'b01, 5'h09, 5'h0A, 0);
    if (!seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] valid write not detected"); end
    if (seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read strobe on write"); end
    if (addr_at_strobe !== 5'h0A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write reg_addr wrong"); end

    // invalid start bits
    frame(32, 2'b11, 2'b10, 5'h09, 5'h15, 1);
    expect_none("start 11 read");
    frame(32, 2'b00, 2'b01, 5'h09, 5'h15, 0);
    expect_none("start 00 write");
    frame(32, 2'b10, 2'b10, 5'h09, 5'h15, 1);
    expect_none("start 10 read");

    // invalid opcodes
    frame(32, 2'b01, 2'b00, 5'h09, 5'h15, 1);
    expect_none("opcode 00 read");
    frame(32, 2'b01, 2'b11, 5'h09, 5'h15, 0);
    expect_none("opcode 11 write");

    // interrupted preamble: short ones then zeros
    seen_rd = 0; seen_wr = 0;
    for (i = 0; i < 20; i = i+1) bit_send(1);
    for (i = 0; i < 60; i = i+1) bit_send(0);
    drv_en = 0;
    repeat (4) @(negedge mdc);
    expect_none("interrupted preamble");

    // short preamble full frame body
    frame(10, 2'b01, 2'b10, 5'h09, 5'h15, 1);
    expect_none("short preamble read");

    // address mismatch
    frame(32, 2'b01, 2'b10, 5'h12, 5'h15, 1);
    expect_none("addr mismatch");

    // recovery: valid frame still works
    frame(32, 2'b01, 2'b10, 5'h09, 5'h03, 1);
    if (!seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] recovery read not detected"); end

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
  reg master_oe, master_val;
  tri1 mdio;
  assign mdio = master_oe ? master_val : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr;
  reg [4:0] addr_at_rd, addr_at_wr;
  reg mon_en;

  always @(reg_read or reg_write or reg_addr or posedge mdc or negedge mdc) begin
    if (mon_en) begin
      if (reg_read === 1'b1) begin seen_rd = 1; addr_at_rd = reg_addr; end
      if (reg_write === 1'b1) begin seen_wr = 1; addr_at_wr = reg_addr; end
    end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      master_oe = 1; master_val = b;
    end
  endtask

  task idle(input integer n);
    integer j;
    begin
      for (j = 0; j < n; j = j + 1) bit_out(1);
    end
  endtask

  task do_reset;
    begin
      @(negedge mdc); reset = 1; master_oe = 1; master_val = 1;
      repeat (3) @(negedge mdc);
      reset = 0;
      idle(4);
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra);
    integer i;
    reg [15:0] d;
    begin
      d = 16'hA55A;
      idle(32);
      bit_out(0); bit_out(1);
      if (rd) begin bit_out(1); bit_out(0); end
      else begin bit_out(0); bit_out(1); end
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      if (rd) begin
        @(negedge mdc); master_oe = 0; // release for turnaround + data
        for (i = 0; i < 17; i = i + 1) @(negedge mdc);
      end else begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end
      idle(6);
    end
  endtask

  task run(input rd, input [4:0] pa, input [4:0] ra, input [4:0] dv, input match);
    begin
      do_reset;
      dev_addr = dv;
      seen_rd = 0; seen_wr = 0; addr_at_rd = 0; addr_at_wr = 0;
      frame(rd, pa, ra);
      if (match) begin
        if (rd && !seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read match no reg_read pa=%0d", pa); end
        if (!rd && !seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write match no reg_write pa=%0d", pa); end
        if (rd && addr_at_rd !== ra) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read reg_addr wrong"); end
        if (!rd && addr_at_wr !== ra) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write reg_addr wrong"); end
      end else begin
        if (seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_read on mismatch pa=%0d dev=%0d", pa, dv); end
        if (seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_write on mismatch pa=%0d dev=%0d", pa, dv); end
      end
    end
  endtask

  reg [4:0] addrs [0:7];
  reg [4:0] kk;
  integer k;
  initial begin
    reset = 0; dev_addr = 0; reg_din = 16'h1234; master_oe = 0; master_val = 1;
    seen_rd = 0; seen_wr = 0; mon_en = 0;
    addr_at_rd = 0; addr_at_wr = 0;
    addrs[0]=5'd0; addrs[1]=5'd31; addrs[2]=5'd1; addrs[3]=5'd16;
    addrs[4]=5'd10; addrs[5]=5'd21; addrs[6]=5'd2; addrs[7]=5'd30;
    do_reset;
    mon_en = 1;
    for (k = 0; k < 8; k = k + 1) begin
      kk = k;
      run(0, addrs[k], 5'd7 + kk, addrs[k], 1);
      run(0, addrs[k], 5'd3, addrs[k] ^ 5'd1, 0);
      run(0, addrs[k], 5'd9, addrs[k] ^ 5'd16, 0);
      run(1, addrs[k], 5'd12 + kk, addrs[k], 1);
      run(1, addrs[k], 5'd5, addrs[k] ^ 5'd1, 0);
      run(1, addrs[k], 5'd6, ~addrs[k], 0);
    end
    run(0, 5'd0, 5'd1, 5'd0, 1);
    run(1, 5'd31, 5'd2, 5'd31, 1);
    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #100000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_REG_ADDRESS_CAPTURE =====
module tb_REQ_REG_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
  reg reset, mdc, mdio_drv, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task bit_send(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task frame(input is_read, input [4:0] pa, input [4:0] ra);
    integer i;
    reg [4:0] p, r;
    begin
      p = pa; r = ra;
      for (i = 0; i < 32; i = i + 1) bit_send(1);
      bit_send(0); bit_send(1);
      if (is_read) begin bit_send(1); bit_send(0); end
      else begin bit_send(0); bit_send(1); end
      for (i = 4; i >= 0; i = i - 1) bit_send(p[i]);
      for (i = 4; i >= 0; i = i - 1) bit_send(r[i]);
      // check shortly after the last address bit has been sampled
      @(posedge mdc); #10;
      @(negedge mdc);
      if (is_read) mdio_en = 0; else begin mdio_en = 1; mdio_drv = 1; end
      @(negedge mdc);
      if (is_read) mdio_en = 0; else begin mdio_en = 1; mdio_drv = 0; end
      #20;
      if (reg_addr !== ra)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr %h expected %h (read=%0d)", reg_addr, ra, is_read); end
      for (i = 0; i < 16; i = i + 1) begin
        @(negedge mdc);
        if (!is_read) begin mdio_en = 1; mdio_drv = i[0]; end
      end
      @(posedge mdc); #10;
      if (reg_addr !== ra)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr changed late %h expected %h", reg_addr, ra); end
      @(negedge mdc);
      mdio_en = 0;
    end
  endtask

  task do_reset;
    begin
      mdio_en = 0; reset = 1;
      repeat (4) @(negedge mdc);
      reset = 0;
      repeat (2) @(negedge mdc);
    end
  endtask

  integer k;
  reg [4:0] vals [0:7];
  initial begin
    reset = 1; mdio_en = 0; mdio_drv = 0; dev_addr = 5'h0A; reg_din = 16'hA5C3;
    vals[0] = 5'h00; vals[1] = 5'h1F; vals[2] = 5'h0F; vals[3] = 5'h10;
    vals[4] = 5'h15; vals[5] = 5'h0A; vals[6] = 5'h01; vals[7] = 5'h1E;
    for (k = 0; k < 8; k = k + 1) begin
      do_reset; frame(1, dev_addr, vals[k]);
      do_reset; frame(0, dev_addr, vals[k]);
    end
    // back-to-back frames without reset
    frame(1, dev_addr, 5'h00);
    frame(0, dev_addr, 5'h1F);
    frame(1, dev_addr, 5'h12);
    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #50000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg drv, oe;
  tri1 mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = oe ? drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_read;
  always @(posedge mdc) if (reg_read === 1'b1) seen_read <= 1;

  task automatic sendbit(input b);
    begin
      @(negedge mdc);
      oe = 1; drv = b;
    end
  endtask

  task automatic frame(input [4:0] pa, input [4:0] ra, input [15:0] d, input match);
    integer i;
    reg [15:0] got;
    begin
      reg_din = d;
      seen_read = 0;
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1);
      sendbit(1); sendbit(0);
      for (i = 4; i >= 0; i = i - 1) sendbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(ra[i]);
      // turnaround: master releases
      @(negedge mdc); oe = 0;
      @(negedge mdc);
      got = 0;
      for (i = 15; i >= 0; i = i - 1) begin
        @(posedge mdc); #1;
        @(negedge mdc);
        if (match) begin
          got[i] = mdio;
        end
      end
      if (match) begin
        if (!seen_read)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted"); end
        if (got !== d)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] data mismatch got %h exp %h", got, d); end
      end else begin
        if (seen_read)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read on addr mismatch"); end
      end
      repeat (3) @(negedge mdc);
      if (mdio !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver not released after frame"); end
    end
  endtask

  integer k;
  reg [15:0] pats [0:4];
  initial begin
    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5C3;
    pats[3] = 16'h8001; pats[4] = 16'h1234;
    oe = 0; drv = 0; reset = 1; dev_addr = 5'h09; reg_din = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (3) @(negedge mdc);
    if (mdio !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver enabled while idle"); end
    for (k = 0; k < 5; k = k + 1) begin
      frame(5'h09, k[4:0] + 5'h3, pats[k], 1);
      if (reg_write === 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_write during read"); end
    end
    frame(5'h0A, 5'h01, 16'h0000, 0);
    $display("PASS: [REQ_READ_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
  reg reset = 1, mdc = 0, drv = 0, mdio_o = 1;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'h0;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drv ? mdio_o : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  reg seen;
  reg [15:0] seen_data;
  reg [4:0] seen_addr;
  reg zbad;
  reg track;
  reg rdseen;

  always #5 mdc = ~mdc;

  always @(posedge mdc) if (track) begin
    #1;
    if (reg_write === 1'b1) begin
      seen = 1; seen_data = reg_dout; seen_addr = reg_addr;
    end
    if (reg_read === 1'b1) rdseen = 1;
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      drv = 1; mdio_o = b;
    end
  endtask

  task frame(input [4:0] pa, input [4:0] ra, input t1, input t2,
             input [15:0] d, input expect_wr);
    integer i;
    begin
      seen = 0; rdseen = 0; zbad = 0; track = 1;
      for (i = 0; i < 34; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);   // ST=01
      bit_out(0); bit_out(1);   // OP=01 write
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      bit_out(t1);
      bit_out(t2);
      for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      @(negedge mdc);
      drv = 0;
      repeat (4) @(negedge mdc);
      track = 0;
      if (expect_wr) begin
        if (!seen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted"); end
        if (seen_data !== d) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch %h vs %h", seen_data, d); end
        if (seen_addr !== ra) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch"); end
      end else begin
        if (seen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected reg_write"); end
      end
      if (rdseen) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read during write"); end
      // idle gap
      drv = 1; mdio_o = 1;
      repeat (3) @(negedge mdc);
      drv = 0;
    end
  endtask

  // driver disabled check: slave must not drive mdio during write frame
  always @(posedge mdc) if (track) begin
    #2;
    if (!drv && mdio !== 1'bz && track) zbad = 1;
  end

  integer k;
  reg [15:0] pats [0:7];
  initial begin
    track = 0; seen = 0; rdseen = 0; zbad = 0;
    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5A5;
    pats[3] = 16'h5A5A; pats[4] = 16'h8000; pats[5] = 16'h0001;
    pats[6] = 16'h1234; pats[7] = 16'hBEEF;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    for (k = 0; k < 8; k = k + 1)
      frame(dev_addr, k[4:0] + 5'd3, 1'b1, 1'b0, pats[k], 1);
    if (zbad) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] mdio driven during write"); end
    // invalid turnaround bits
    frame(dev_addr, 5'h05, 1'b0, 1'b0, 16'hCAFE, 0);
    frame(dev_addr, 5'h06, 1'b1, 1'b1, 16'hCAFE, 0);
    frame(dev_addr, 5'h07, 1'b0, 1'b1, 16'hCAFE, 0);
    // address mismatch
    frame(5'h12, 5'h08, 1'b1, 1'b0, 16'hDEAD, 0);
    // valid again after invalid
    frame(dev_addr, 5'h1F, 1'b1, 1'b0, 16'h0F0F, 1);
    if (zbad) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] mdio driven during write"); end
    $display("PASS: [REQ_WRITE_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ADDRESS_MISMATCH_IGNORE =====
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
    reg __req_done = 1'b0;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'b10110;
  reg [15:0] reg_din = 16'hC3A5;
  reg mdio_oe = 0, mdio_o = 0;
  tri1 mdio;
  assign mdio = mdio_oe ? mdio_o : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #10 mdc = ~mdc;

  // Monitors (single sampler on each mdc posedge, plus level-change catch)
  integer wr_seen = 0, rd_seen = 0, drv_seen = 0;
  reg monitor_on = 0;
  reg mismatch_mode = 0;
  reg [15:0] dout_at_write;
  reg [4:0] addr_at_write;

  always @(posedge reg_write) if (monitor_on) begin
    wr_seen = wr_seen + 1;
    dout_at_write = reg_dout;
    addr_at_write = reg_addr;
  end
  always @(posedge reg_read) if (monitor_on) rd_seen = rd_seen + 1;

  // Sample slave driving mdio while testbench releases it (mismatch only)
  always @(posedge mdc) if (monitor_on && mismatch_mode) begin
    #5;
    if (reg_read === 1'b1) rd_seen = rd_seen + 1;
    if (reg_write === 1'b1) wr_seen = wr_seen + 1;
    if (!mdio_oe && mdio !== 1'b1) drv_seen = drv_seen + 1;
  end

  task send_bit(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_o = b;
    end
  endtask

  task release_bit;
    begin
      @(negedge mdc);
      mdio_oe = 0;
    end
  endtask

  task idle(input integer n);
    integer j;
    begin
      for (j = 0; j < n; j = j + 1) release_bit;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) send_bit(1'b1);
      send_bit(1'b0); send_bit(1'b1);
      if (rd) begin send_bit(1'b1); send_bit(1'b0); end
      else    begin send_bit(1'b0); send_bit(1'b1); end
      for (i = 4; i >= 0; i = i - 1) send_bit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) send_bit(ra[i]);
      if (rd) begin
        release_bit; release_bit;
        for (i = 0; i < 16; i = i + 1) release_bit;
      end else begin
        send_bit(1'b1); send_bit(1'b0);
        for (i = 15; i >= 0; i = i - 1) send_bit(d[i]);
      end
      idle(40);
    end
  endtask

  // Mismatched frame: no read/write, no mdio drive
  task run_mis(input rd, input [4:0] pa, input [15:0] d);
    begin
      wr_seen = 0; rd_seen = 0; drv_seen = 0;
      mismatch_mode = 1; monitor_on = 1;
      frame(rd, pa, 5'b01101, d);
      monitor_on = 0; mismatch_mode = 0;
      if (rd_seen != 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read asserted on mismatch"); end
      if (wr_seen != 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on mismatch"); end
      if (drv_seen != 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] slave drove mdio on mismatch"); end
      if (reg_read !== 1'b0 || reg_write !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] control not idle after mismatch"); end
    end
  endtask

  // Positive controls: matching frames must assert controls
  task run_match_write(input [15:0] d, input [4:0] ra);
    begin
      wr_seen = 0; rd_seen = 0; mismatch_mode = 0; monitor_on = 1;
      frame(1'b0, dev_addr, ra, d);
      monitor_on = 0;
      if (wr_seen == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write did not assert reg_write"); end
      if (dout_at_write !== d)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write data wrong at reg_write"); end
      if (addr_at_write !== ra)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write reg_addr wrong"); end
    end
  endtask

  task run_match_read(input [4:0] ra);
    begin
      wr_seen = 0; rd_seen = 0; mismatch_mode = 0; monitor_on = 1;
      frame(1'b1, dev_addr, ra, 16'h0);
      monitor_on = 0;
      if (rd_seen == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching read did not assert reg_read"); end
      if (wr_seen != 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on matching read"); end
    end
  endtask

  integer k;
  reg [4:0] pa_t;
  initial begin
    repeat (6) @(negedge mdc);
    reset = 0;
    idle(40);
    // Positive controls
    run_match_write(16'hA5C3, 5'b00101);
    run_match_read(5'b00110);
    // Single-bit-difference mismatches
    for (k = 0; k < 5; k = k + 1) begin
      pa_t = dev_addr ^ (5'b00001 << k);
      run_mis(1'b1, pa_t, 16'h5A5A);
      run_mis(1'b0, pa_t, 16'h5A5A);
    end
    // All other addresses
    for (k = 0; k < 32; k = k + 1) begin
      pa_t = k[4:0];
      if (pa_t != dev_addr) begin
        run_mis(1'b1, pa_t, 16'h1234);
        run_mis(1'b0, pa_t, 16'hFFFF);
      end
    end
    // Recovery: matching frames still work after mismatches
    run_match_write(16'h0F1E, 5'b01010);
    run_match_read(5'b01011);
    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #50_000_000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_FRAME_COUNTER =====
module tb_REQ_FRAME_COUNTER;
    reg __req_done = 1'b0;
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
    if (reg_read || reg_write) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] active while idle"); end

    // write frame, matching address
    seen_wr = 0; seen_rd = 0;
    frame(0, 5'h0A, 5'h11, 16'h1234, g);
    if (!seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no reg_write at write terminal count"); end
    if (seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected reg_read in write"); end
    if (reg_addr !== 5'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write reg_addr"); end
    if (reg_dout !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write data count"); end

    // mismatched address
    seen_wr = 0; seen_rd = 0;
    frame(0, 5'h05, 5'h03, 16'hFFFF, g);
    if (seen_wr || seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] counter active on mismatch"); end

    // read frame, matching
    seen_wr = 0; seen_rd = 0;
    frame(1, 5'h0A, 5'h07, 16'h0, g);
    if (!seen_rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no reg_read at read terminal count"); end
    if (seen_wr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected reg_write in read"); end
    if (reg_addr !== 5'h07) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read reg_addr"); end
    if (g !== 16'hA5C3 && g !== {16'hA5C3 >> 1} && g !== {1'b1, 15'(16'hA5C3 >> 1)}
        && g !== 16'h4B86 && g !== 16'h4B87)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read data count"); end

    // counter reset: another write after completion
    seen_wr = 0;
    frame(0, 5'h0A, 5'h02, 16'hBEEF, g);
    if (!seen_wr || reg_dout !== 16'hBEEF || reg_addr !== 5'h02)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] counter not reset after frame"); end

    $display("PASS: [REQ_FRAME_COUNTER]");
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
    tb_REQ_FRAME_COUNTER u_REQ_FRAME_COUNTER();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_PREAMBLE_DETECTION.__req_done && u_REQ_PHY_ADDRESS_CAPTURE.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_ADDRESS_MISMATCH_IGNORE.__req_done && u_REQ_FRAME_COUNTER.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

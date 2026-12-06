`timescale 1ns/1ps
module tb_REQ_READ_OPERATION;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'h0000;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  reg mdio_drv = 1, mdio_en = 1;
  wire mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #50 mdc = ~mdc;

  localparam N = 44;
  reg [N-1:0] drv_v, val_v, rd_v;
  reg [4:0]  addr_at_rd;
  reg        addr_seen;
  integer    cfg_pre, cfg_rel;

  task fail(input [511:0] m);
    $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s", m);
  endtask

  task send_bit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  // Run one read frame, capture per-cycle observations
  task run_frame(input [4:0] pa, input [4:0] ra, input [15:0] d,
                 input integer pre, input integer rel);
    integer i;
    begin
      reg_din = d;
      for (i = 0; i < pre; i = i + 1) send_bit(1);
      send_bit(0); send_bit(1);
      send_bit(1); send_bit(0);
      for (i = 4; i >= 0; i = i - 1) send_bit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) send_bit(ra[i]);
      drv_v = 0; val_v = 0; rd_v = 0; addr_seen = 0; addr_at_rd = 0;
      for (i = 0; i < N; i = i + 1) begin
        @(negedge mdc);
        if (i == 0 && rel == 0) mdio_en = 0;
        if (i == 0 && rel > 0) begin mdio_en = 1; mdio_drv = 1; end
        if (i == rel && rel > 0) mdio_en = 0;
        #45;
        drv_v[i] = (mdio !== 1'bz);
        val_v[i] = (mdio === 1'b1);
        rd_v[i]  = (reg_read === 1'b1);
        if (reg_read === 1'b1 && !addr_seen) begin
          addr_seen = 1; addr_at_rd = reg_addr;
        end
        if (reg_write === 1'b1) fail("reg_write asserted during read");
        if (mdio === 1'bx) fail("mdio is X");
      end
      // idle: master high, then released
      mdio_en = 1; mdio_drv = 1;
      repeat (4) @(negedge mdc);
      mdio_en = 0;
      repeat (3) @(negedge mdc);
      #10;
      if (mdio !== 1'bz) fail("driver not disabled after frame");
      if (reg_read === 1'b1) fail("reg_read still asserted after frame");
    end
  endtask

  task read_test(input [4:0] pa, input [4:0] ra, input [15:0] d, input expect_drive);
    integer i, s, n;
    reg [15:0] w;
    begin
      run_frame(pa, ra, d, cfg_pre, cfg_rel);
      if (expect_drive) begin
        s = -1;
        for (i = N-1; i >= 0; i = i - 1) if (drv_v[i]) s = i;
        if (s < 0) fail("slave never drove mdio on read");
        if (val_v[s] !== 1'b0) fail("turnaround bit not driven low");
        if (s + 19 >= N) fail("data window truncated");
        for (i = 0; i < 17; i = i + 1)
          if (!drv_v[s+i]) fail("driver not enabled through turnaround+data");
        for (i = 0; i < 16; i = i + 1) w[15-i] = val_v[s+1+i];
        if (w !== d) begin
          $display("exp %h got %h", d, w);
          fail("read data mismatch (MSB first)");
        end
        n = 0;
        for (i = s; i < s + 18; i = i + 1) if (rd_v[i]) n = n + 1;
        if (n == 0) fail("reg_read not asserted during data phase");
        if (!addr_seen) fail("reg_read never asserted");
        if (addr_at_rd !== ra) fail("reg_addr mismatch when reg_read asserted");
        if (drv_v[s+17] || drv_v[s+18]) fail("driver not released after data");
      end else begin
        if (drv_v != 0) fail("driven on mismatched address");
        if (addr_seen) fail("reg_read asserted on mismatched address");
      end
    end
  endtask

  integer p, r, found;
  initial begin
    mdio_en = 1; mdio_drv = 1;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    mdio_en = 0; #10;
    if (mdio !== 1'bz) fail("idle driver enabled");

    // calibrate preamble length and master release point
    found = 0; cfg_pre = 32; cfg_rel = 0;
    for (p = 0; p < 2 && !found; p = p + 1)
      for (r = 0; r < 3 && !found; r = r + 1) begin
        run_frame(5'h09, 5'h03, 16'hA5C3, (p == 0) ? 32 : 34, r);
        if (drv_v != 0) begin
          found = 1; cfg_pre = (p == 0) ? 32 : 34; cfg_rel = r;
        end
      end
    if (!found) fail("slave never drove mdio on read");

    read_test(5'h09, 5'h03, 16'h0000, 1);
    read_test(5'h09, 5'h11, 16'hFFFF, 1);
    read_test(5'h09, 5'h1A, 16'hA5C3, 1);
    read_test(5'h09, 5'h05, 16'h8001, 1);
    read_test(5'h09, 5'h06, 16'h7FFE, 1);
    read_test(5'h0A, 5'h03, 16'h1234, 0);
    read_test(5'h09, 5'h0C, 16'h5A5A, 1);
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end

  initial begin
    #40000000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] timeout");
  end
endmodule

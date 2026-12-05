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

  reg [31:0] drv_v;   // per-cycle: slave driving (non-Z)
  reg [31:0] val_v;   // per-cycle: mdio value
  reg [31:0] rd_v;    // per-cycle: reg_read
  reg [4:0]  addr_at_rd;
  reg        addr_seen;

  task fail(input [511:0] m);
    $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s", m);
  endtask

  task send_bit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task frame(input [4:0] pa, input [4:0] ra, input [15:0] d, input expect_drive);
    integer i, s, n;
    reg [15:0] w;
    begin
      reg_din = d;
      for (i = 0; i < 34; i = i + 1) send_bit(1);
      send_bit(0); send_bit(1);          // ST
      send_bit(1); send_bit(0);          // OP read
      for (i = 4; i >= 0; i = i - 1) send_bit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) send_bit(ra[i]);
      drv_v = 0; val_v = 0; rd_v = 0; addr_seen = 0; addr_at_rd = 0;
      // master releases from first turnaround bit
      for (i = 0; i < 28; i = i + 1) begin
        @(negedge mdc);
        if (i == 0) mdio_en = 0;
        #45; // just before posedge, settled
        drv_v[i] = (mdio !== 1'bz);
        val_v[i] = (mdio === 1'b1);
        rd_v[i]  = (reg_read === 1'b1);
        if (reg_read === 1'b1 && !addr_seen) begin
          addr_seen = 1; addr_at_rd = reg_addr;
        end
        if (reg_write === 1'b1) fail("reg_write asserted during read");
        if (mdio === 1'bx) fail("mdio is X");
      end
      if (expect_drive) begin
        s = -1;
        for (i = 27; i >= 0; i = i - 1) if (drv_v[i]) s = i;
        if (s < 0) fail("slave never drove mdio on read");
        if (val_v[s] !== 1'b0) fail("turnaround bit not driven low");
        if (s + 16 >= 28) fail("data window truncated");
        for (i = 0; i < 17; i = i + 1)
          if (!drv_v[s+i]) fail("driver not enabled through turnaround+data");
        for (i = 0; i < 16; i = i + 1) w[15-i] = val_v[s+1+i];
        if (w !== d) begin
          $display("exp %h got %h", d, w);
          fail("read data mismatch (MSB first)");
        end
        n = 0;
        for (i = s; i < s + 18; i = i + 1) if (i < 28 && rd_v[i]) n = n + 1;
        if (n == 0) fail("reg_read not asserted during data phase");
        if (!addr_seen) fail("reg_read never asserted");
        if (addr_at_rd !== ra) fail("reg_addr mismatch when reg_read asserted");
        if (drv_v[s+17] || drv_v[s+18]) fail("driver not released after data");
      end else begin
        if (drv_v != 0) fail("driven on mismatched address");
        if (addr_seen) fail("reg_read asserted on mismatched address");
      end
      // idle: master idles high then releases; driver must be off
      mdio_en = 1; mdio_drv = 1;
      repeat (4) @(negedge mdc);
      mdio_en = 0;
      repeat (3) @(negedge mdc);
      #10;
      if (mdio !== 1'bz) fail("driver not disabled after frame");
      if (reg_read === 1'b1) fail("reg_read still asserted after frame");
    end
  endtask

  initial begin
    mdio_en = 1; mdio_drv = 1;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    mdio_en = 0; #10;
    if (mdio !== 1'bz) fail("idle driver enabled");
    frame(5'h09, 5'h03, 16'h0000, 1);
    frame(5'h09, 5'h11, 16'hFFFF, 1);
    frame(5'h09, 5'h1A, 16'hA5C3, 1);
    frame(5'h09, 5'h05, 16'h8001, 1);
    frame(5'h09, 5'h06, 16'h7FFE, 1);
    frame(5'h0A, 5'h03, 16'h1234, 0);
    frame(5'h09, 5'h0C, 16'h5A5A, 1);
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end

  initial begin
    #20000000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] timeout");
  end
endmodule

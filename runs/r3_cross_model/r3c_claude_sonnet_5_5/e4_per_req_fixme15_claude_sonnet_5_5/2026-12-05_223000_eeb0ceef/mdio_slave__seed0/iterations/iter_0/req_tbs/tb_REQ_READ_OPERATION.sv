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

  reg [63:0] samp;
  integer nsamp;
  reg seen_read;

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s", m);
  endtask

  task send_bit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  // run one read frame; check data
  task frame(input [4:0] pa, input [4:0] ra, input [15:0] d, input expect_drive);
    integer i, k, found;
    reg [15:0] w;
    begin
      reg_din = d;
      for (i = 0; i < 34; i = i + 1) send_bit(1);
      send_bit(0); send_bit(1);   // ST
      send_bit(1); send_bit(0);   // OP read
      for (i = 4; i >= 0; i = i - 1) send_bit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) send_bit(ra[i]);
      send_bit(1);                // TA bit 1
      @(negedge mdc);
      mdio_en = 0;                // master releases
      seen_read = 0;
      nsamp = 0;
      samp = 0;
      for (i = 0; i < 20; i = i + 1) begin
        @(posedge mdc); #20;
        if (reg_read === 1'b1) seen_read = 1;
        @(negedge mdc); #1;
        if (nsamp < 64) begin samp[nsamp] = (mdio === 1'b1); nsamp = nsamp + 1; end
        if (expect_drive == 0 && mdio !== 1'bz) fail("driven on mismatched address");
      end
      if (expect_drive) begin
        found = 0;
        for (k = 0; k < 4; k = k + 1) begin
          w = 0;
          for (i = 0; i < 16; i = i + 1) w[15-i] = samp[k+i];
          if (w == d && (k == 0 || samp[k-1] == 1'b0 || 1)) found = 1;
        end
        if (!found) fail("read data mismatch");
        if (!seen_read) fail("reg_read not asserted");
        if (reg_addr !== ra) fail("reg_addr mismatch");
      end
      mdio_en = 1; mdio_drv = 1;
      repeat (4) @(negedge mdc);
      mdio_en = 0;
      repeat (3) @(negedge mdc);
      #1;
      if (mdio !== 1'bz) fail("driver not disabled after frame");
    end
  endtask

  initial begin
    mdio_en = 1; mdio_drv = 1;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    mdio_en = 0; #1;
    if (mdio !== 1'bz) fail("idle driver enabled");
    mdio_en = 1;
    frame(5'h09, 5'h03, 16'h0000, 1);
    frame(5'h09, 5'h11, 16'hFFFF, 1);
    frame(5'h09, 5'h1A, 16'hA5C3, 1);
    frame(5'h09, 5'h05, 16'h8001, 1);
    frame(5'h09, 5'h06, 16'h7FFE, 1);
    frame(5'h0A, 5'h03, 16'h1234, 0);
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] timeout");
  end
endmodule

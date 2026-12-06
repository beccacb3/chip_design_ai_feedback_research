`timescale 1ns/1ps
module tb_REQ_WRITE_OPERATION;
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
    begin $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %0s", m); end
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
    $finish;
  end
endmodule

`timescale 1ns/1ps
module tb_REQ_REG_ADDRESS_CAPTURE;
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
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr=%h expected %h (%0s)", reg_addr, exp, what);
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
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] timeout");
  end
endmodule

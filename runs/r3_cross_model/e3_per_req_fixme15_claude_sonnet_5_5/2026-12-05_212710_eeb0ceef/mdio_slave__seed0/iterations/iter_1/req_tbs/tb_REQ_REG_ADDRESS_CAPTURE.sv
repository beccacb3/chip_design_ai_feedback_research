`timescale 1ns/1ps
module tb_REQ_REG_ADDRESS_CAPTURE;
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
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr %h != %h after address phase (rd=%0d)", reg_addr, ra, rd);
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
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr %h != %h at frame end (rd=%0d)", reg_addr, ra, rd);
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
    $finish;
  end
endmodule

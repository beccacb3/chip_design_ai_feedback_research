`timescale 1ns/1ps
module tb;
  reg reset=1, mdc=0;
  reg mdio_o=1, mdio_oe=0;
  reg [4:0] dev_addr=5'h09;
  reg [15:0] reg_din=16'h0;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio = mdio_oe ? mdio_o : 1'bz;

  mdio_slave dut(.reset(reset),.mdc(mdc),.mdio(mdio),.dev_addr(dev_addr),
    .reg_addr(reg_addr),.reg_read(reg_read),.reg_write(reg_write),
    .reg_dout(reg_dout),.reg_din(reg_din));

  always #50 mdc = ~mdc;

  reg seen_w, seen_r;
  reg [4:0] a_w, a_r;
  reg [15:0] d_w;
  reg zbad;
  always @(posedge mdc) begin
    if (reg_write) begin seen_w=1; a_w=reg_addr; d_w=reg_dout; end
    if (reg_read) begin seen_r=1; a_r=reg_addr; end
  end

  task bitw(input b);
    begin @(negedge mdc); mdio_oe=1; mdio_o=b; end
  endtask

  task hdr(input [1:0] op, input [4:0] pa, input [4:0] ra);
    integer i;
    begin
      for (i=0;i<32;i=i+1) bitw(1);
      bitw(0); bitw(1);
      bitw(op[1]); bitw(op[0]);
      for (i=4;i>=0;i=i-1) bitw(pa[i]);
      for (i=4;i>=0;i=i-1) bitw(ra[i]);
    end
  endtask

  task do_write(input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      seen_w=0; seen_r=0;
      hdr(2'b01, pa, ra);
      bitw(1); bitw(0);
      for (i=15;i>=0;i=i-1) bitw(d[i]);
      @(negedge mdc); mdio_oe=0;
      repeat(6) @(negedge mdc);
    end
  endtask

  reg [15:0] rd;
  task do_read(input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      seen_w=0; seen_r=0; rd=0; zbad=0;
      reg_din=d;
      hdr(2'b10, pa, ra);
      bitw(1);
      @(negedge mdc); mdio_oe=0;
      for (i=0;i<16;i=i+1) begin
        @(posedge mdc); #10;
        rd = {rd[14:0], mdio};
        if (mdio===1'bz) zbad=1;
      end
      @(negedge mdc);
      repeat(6) @(negedge mdc);
    end
  endtask

  initial begin
    repeat(3) @(negedge mdc);
    reset=1; repeat(3) @(negedge mdc); reset=0;
    repeat(2) @(negedge mdc);
    if (reg_write!==1'b0 || reg_read!==1'b0) $fatal(1,"FAIL: strobes after reset");

    do_write(5'h09, 5'h12, 16'hA55A);
    if (!seen_w) $fatal(1,"FAIL: no reg_write");
    if (seen_r) $fatal(1,"FAIL: spurious reg_read on write");
    if (a_w!==5'h12) $fatal(1,"FAIL: write reg_addr");
    if (d_w!==16'hA55A) $fatal(1,"FAIL: write data");

    do_write(5'h09, 5'h1F, 16'h1234);
    if (!seen_w || a_w!==5'h1F || d_w!==16'h1234) $fatal(1,"FAIL: second write");

    do_write(5'h08, 5'h03, 16'hFFFF);
    if (seen_w || seen_r) $fatal(1,"FAIL: write with wrong phy addr accepted");

    do_read(5'h09, 5'h05, 16'hC3A1);
    if (!seen_r) $fatal(1,"FAIL: no reg_read");
    if (seen_w) $fatal(1,"FAIL: spurious reg_write on read");
    if (a_r!==5'h05) $fatal(1,"FAIL: read reg_addr");
    if (zbad) $fatal(1,"FAIL: mdio not driven during read");
    if (rd!==16'hC3A1) $fatal(1,"FAIL: read data mismatch");

    do_read(5'h09, 5'h06, 16'h0F0F);
    if (!seen_r || rd!==16'h0F0F) $fatal(1,"FAIL: second read");

    do_read(5'h11, 5'h05, 16'h5555);
    if (seen_r || seen_w) $fatal(1,"FAIL: read with wrong phy addr accepted");
    if (!(mdio===1'bz)) $fatal(1,"FAIL: mdio driven on mismatch");

    // reset mid-frame then valid write
    seen_w=0;
    repeat(40) @(negedge mdc);
    reset=1; repeat(2) @(negedge mdc); reset=0;
    do_write(5'h09, 5'h0A, 16'hBEEF);
    if (!seen_w || a_w!==5'h0A || d_w!==16'hBEEF) $fatal(1,"FAIL: write after reset");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #20000000;
    $fatal(1,"FAIL: timeout");
  end
endmodule

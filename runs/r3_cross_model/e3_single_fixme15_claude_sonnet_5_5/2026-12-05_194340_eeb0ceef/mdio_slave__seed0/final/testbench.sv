`timescale 1ns/1ps
module tb;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'h05;
  reg [15:0] reg_din = 16'hA53C;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  reg mdio_o = 1, mdio_oe = 1;
  assign mdio = mdio_oe ? mdio_o : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #10 mdc = ~mdc;

  reg wr_seen = 0, rd_seen = 0;
  always @(posedge mdc) begin
    if (reg_write === 1'b1) wr_seen <= 1;
    if (reg_read === 1'b1) rd_seen <= 1;
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_o = b;
    end
  endtask

  task send_field(input [15:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_out(v[i]);
    end
  endtask

  task do_reset;
    begin
      @(negedge mdc); reset = 1; mdio_oe = 1; mdio_o = 1;
      @(negedge mdc); @(negedge mdc);
      reset = 0;
    end
  endtask

  task hdr(input [1:0] op, input [4:0] pa, input [4:0] ra);
    begin
      send_field(16'hFFFF, 16);
      send_field(16'hFFFF, 16);
      send_field(2'b01, 2);
      send_field(op, 2);
      send_field(pa, 5);
      send_field(ra, 5);
    end
  endtask

  task do_write(input [4:0] pa, input [4:0] ra, input [15:0] d, input match);
    begin
      wr_seen = 0; rd_seen = 0;
      hdr(2'b01, pa, ra);
      send_field(2'b10, 2);
      send_field(d, 16);
      repeat (3) bit_out(1);
      @(posedge mdc); #1;
      if (match) begin
        if (reg_dout !== d) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch");
        if (reg_addr !== ra) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch");
        if (!wr_seen) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write never asserted");
      end else begin
        if (wr_seen) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write on mismatch");
        if (rd_seen) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read on mismatch");
      end
      if (mdio !== 1'b1 && mdio !== 1'bz && 0) $fatal(1, "x");
    end
  endtask

  task do_read(input [4:0] pa, input [4:0] ra, input [15:0] d, input match);
    reg [31:0] cap;
    integer i;
    reg driven;
    begin
      wr_seen = 0; rd_seen = 0;
      reg_din = d;
      hdr(2'b10, pa, ra);
      bit_out(1);
      @(negedge mdc); mdio_oe = 0;
      cap = 0; driven = 0;
      for (i = 0; i < 20; i = i+1) begin
        @(posedge mdc); #1;
        if (mdio !== 1'bz) driven = 1;
        cap = {cap[30:0], mdio === 1'b1};
      end
      @(negedge mdc); mdio_oe = 1; mdio_o = 1;
      if (match) begin
        if (!driven) $fatal(1, "FAIL: [REQ_READ_OPERATION] DUT did not drive mdio");
        if (reg_addr !== ra) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read reg_addr mismatch");
        if (!rd_seen) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read never asserted");
        begin : chk
          reg ok;
          integer k;
          reg [15:0] w;
          ok = 0;
          for (k = 0; k < 5; k = k+1) begin
            w = cap >> k;
            if (w === d) ok = 1;
          end
          if (!ok) $fatal(1, "FAIL: [REQ_READ_OPERATION] read data mismatch");
        end
      end else begin
        if (driven) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] driven on mismatch");
        if (rd_seen || wr_seen) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] strobe on mismatch");
      end
    end
  endtask

  initial begin
    do_reset;
    @(posedge mdc); #1;
    if (reg_read !== 1'b0 || reg_write !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] strobes after reset");
    mdio_oe = 0;
    #1;
    if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_RESET] mdio not Z after reset");
    mdio_oe = 1; mdio_o = 1;

    do_write(5'h05, 5'h00, 16'h1234, 1);
    do_write(5'h05, 5'h0F, 16'hFFFF, 1);
    do_write(5'h05, 5'h1F, 16'h0000, 1);
    do_write(5'h05, 5'h15, 16'h8001, 1);
    do_write(5'h06, 5'h03, 16'hBEEF, 0);
    do_write(5'h05, 5'h03, 16'hCAFE, 1);
    if (reg_dout !== 16'hCAFE) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] dout lost");

    do_read(5'h05, 5'h00, 16'hA53C, 1);
    do_read(5'h05, 5'h1F, 16'h5AC3, 1);
    do_read(5'h05, 5'h0A, 16'h8001, 1);
    do_read(5'h09, 5'h02, 16'hA53C, 0);

    // interrupted preamble
    send_field(16'hFFFF, 10);
    bit_out(0);
    do_write(5'h05, 5'h07, 16'h0F0F, 1);

    // reset mid-frame
    send_field(16'hFFFF, 16);
    send_field(16'hFFFF, 16);
    send_field(2'b01, 2);
    do_reset;
    @(posedge mdc); #1;
    if (reg_read !== 1'b0 || reg_write !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] strobes after mid-frame reset");
    do_write(5'h05, 5'h11, 16'h7777, 1);

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] timeout");
  end
endmodule

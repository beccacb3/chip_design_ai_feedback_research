`timescale 1ns/1ps
module tb;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg oe, val;
  wire mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = oe ? val : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #10 mdc = ~mdc;

  reg seen_rd, seen_wr, seen_drive;
  reg [15:0] rdbits;
  integer rdcnt;
  reg collecting;
  reg [4:0] exp_ra;
  reg seen_rd_addr_ok, seen_rd_addr_bad;

  always @(posedge mdc) begin
    if (reg_read) begin
      seen_rd <= 1;
      if (reg_addr === exp_ra) seen_rd_addr_ok <= 1;
      else seen_rd_addr_bad <= 1;
    end
    if (reg_write) seen_wr <= 1;
    if (!oe && mdio !== 1'bz && collecting) begin
      seen_drive <= 1;
      if (rdcnt < 16) begin
        rdbits <= {rdbits[14:0], mdio};
        rdcnt <= rdcnt + 1;
      end
    end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      oe = 1; val = b;
    end
  endtask

  task send_bits(input [31:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_out(v[i]);
    end
  endtask

  task clear_flags;
    begin
      seen_rd = 0; seen_wr = 0; seen_drive = 0; rdcnt = 0; rdbits = 0; collecting = 0;
      seen_rd_addr_ok = 0; seen_rd_addr_bad = 0;
    end
  endtask

  task reset_drive(input lvl, input rel);
    begin
      @(negedge mdc);
      reset = 1;
      if (rel) oe = 0; else begin oe = 1; val = lvl; end
      repeat (4) begin
        @(negedge mdc);
        if (reg_read !== 1'b0 || reg_write !== 1'b0)
          $fatal(1, "FAIL: [REQ_RESET] read/write not low in reset");
      end
      @(negedge mdc);
      oe = 0;
      #1;
      if (mdio !== 1'bz)
        $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z in reset");
      @(negedge mdc);
      reset = 0;
      oe = 0;
    end
  endtask

  task do_reset;
    begin
      reset_drive(1'b1, 1);
    end
  endtask

  task frame_pre(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d, input integer npre);
    begin
      clear_flags;
      exp_ra = ra;
      send_bits(32'hFFFFFFFF, npre);
      send_bits(2'b01, 2);
      if (rd) send_bits(2'b10, 2); else send_bits(2'b01, 2);
      send_bits(pa, 5);
      send_bits(ra, 5);
      if (rd) begin
        bit_out(1'b1);
        @(negedge mdc); oe = 0;
        collecting = 1;
        repeat (20) @(negedge mdc);
        collecting = 0;
      end else begin
        send_bits(2'b10, 2);
        send_bits(d, 16);
        @(negedge mdc); oe = 0;
        repeat (4) @(negedge mdc);
      end
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      frame_pre(rd, pa, ra, d, 32);
    end
  endtask

  task chk_write(input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      frame(0, pa, ra, d);
      if (!seen_wr) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted");
      if (reg_dout !== d) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch");
      if (reg_addr !== ra) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch after write");
      if (seen_rd) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected read");
      if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] mdio driven");
    end
  endtask

  task chk_read(input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      reg_din = d;
      frame(1, pa, ra, d);
      if (!seen_rd) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted");
      if (!seen_drive) $fatal(1, "FAIL: [REQ_READ_OPERATION] mdio never driven");
      if (seen_wr) $fatal(1, "FAIL: [REQ_READ_OPERATION] unexpected write");
      if (!seen_rd_addr_ok)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr wrong while reg_read asserted");
      if (seen_rd_addr_bad)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr changed/wrong during read");
      if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] mdio not released after read");
    end
  endtask

  task chk_ignore(input rd);
    begin
      frame(rd, dev_addr ^ 5'h15, 5'h3, 16'hA5A5);
      if (seen_rd || seen_wr)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] control asserted on mismatch");
      if (seen_drive)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] mdio driven on mismatch");
    end
  endtask

  task partial_reset(input lvl, input integer pre, input integer extra);
    begin
      clear_flags;
      send_bits(32'hFFFFFFFF, pre);
      if (extra > 0) begin
        send_bits(2'b01, 2);
        send_bits(2'b01, 2);
        send_bits(5'h0A, 5);
      end
      if (extra > 1) send_bits(5'h07, 5);
      reset_drive(lvl, 0);
      if (seen_wr || seen_rd)
        $fatal(1, "FAIL: [REQ_RESET] op asserted around partial reset");
      clear_flags;
      send_bits(32'h0000FFFF, 20);
      oe = 0;
      repeat (6) @(negedge mdc);
      if (seen_wr || seen_rd)
        $fatal(1, "FAIL: [REQ_RESET] stale state produced op after reset");
      do_reset;
      chk_write(5'h0A, 5'h05, 16'h1234);
    end
  endtask

  integer k;
  reg [4:0] a5;
  initial begin
    reset = 0; oe = 0; val = 1; dev_addr = 5'h0A; reg_din = 0; exp_ra = 0;
    clear_flags;
    do_reset;
    chk_write(5'h0A, 5'h00, 16'h0000);
    chk_write(5'h0A, 5'h0F, 16'hFFFF);
    chk_write(5'h0A, 5'h1F, 16'hA5C3);
    chk_read(5'h0A, 5'h00, 16'h0000);
    chk_read(5'h0A, 5'h11, 16'hFFFF);
    chk_read(5'h0A, 5'h1F, 16'h8001);
    chk_ignore(0);
    chk_ignore(1);

    // register address sweep: all 32 values, read and write
    for (k = 0; k < 32; k = k + 1) begin
      a5 = k[4:0];
      chk_read(5'h0A, a5, {11'h2A5, a5});
      chk_write(5'h0A, a5, {a5, 11'h35A});
    end
    // reversed order, back-to-back overwrite and alternating
    for (k = 31; k >= 0; k = k - 1) begin
      a5 = k[4:0];
      chk_write(5'h0A, a5, {5'h15, a5, 6'h2B});
      chk_read(5'h0A, ~a5, {a5, 11'h4C3});
    end
    chk_read(5'h0A, 5'h15, 16'h1357);
    chk_read(5'h0A, 5'h0A, 16'h2468);
    chk_write(5'h0A, 5'h15, 16'hF0F0);
    chk_write(5'h0A, 5'h0A, 16'h0F0F);
    // other device address
    dev_addr = 5'h15;
    chk_read(5'h15, 5'h0C, 16'hBEEF);
    chk_write(5'h15, 5'h13, 16'hCAFE);
    chk_ignore(1);
    chk_ignore(0);
    dev_addr = 5'h0A;

    for (k = 0; k < 2; k = k + 1) begin
      partial_reset(k[0], 20, 0);
      partial_reset(k[0], 32, 1);
      partial_reset(k[0], 32, 2);
    end

    for (k = 0; k < 2; k = k + 1) begin
      reg_din = 16'hFFFF;
      clear_flags;
      send_bits(32'hFFFFFFFF, 32);
      send_bits(2'b01, 2);
      send_bits(2'b10, 2);
      send_bits(5'h0A, 5);
      send_bits(5'h03, 5);
      bit_out(1'b1);
      @(negedge mdc); oe = 0;
      repeat (6) @(negedge mdc);
      reset = 1;
      repeat (3) @(negedge mdc);
      #1;
      if (mdio !== 1'bz)
        $fatal(1, "FAIL: [REQ_RESET] mdio driven during reset mid-read");
      if (reg_read !== 1'b0 || reg_write !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] read/write high in reset mid-read");
      @(negedge mdc);
      reset = 0;
      repeat (4) @(negedge mdc);
      if (mdio !== 1'bz)
        $fatal(1, "FAIL: [REQ_RESET] mdio driven after reset mid-read");
      do_reset;
      chk_read(5'h0A, 5'h03, 16'h5A5A);
    end

    reset_drive(1'b1, 0);
    clear_flags;
    send_bits(32'hFFFFFFFF, 8);
    send_bits(2'b01, 2);
    send_bits(2'b01, 2);
    send_bits(5'h0A, 5);
    send_bits(5'h05, 5);
    send_bits(2'b10, 2);
    send_bits(16'h4321, 16);
    @(negedge mdc); oe = 0;
    repeat (4) @(negedge mdc);
    if (seen_wr)
      $fatal(1, "FAIL: [REQ_RESET] short preamble accepted after reset");
    reset_drive(1'b0, 0);
    chk_write(5'h0A, 5'h09, 16'h8421);

    clear_flags;
    send_bits(32'hFFFFFFFF, 20);
    bit_out(0);
    send_bits(32'hFFFFFFFF, 32);
    chk_write(5'h0A, 5'h05, 16'h1234);
    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #40000000;
    $fatal(1, "FAIL: [REQ_RESET] timeout");
  end
endmodule

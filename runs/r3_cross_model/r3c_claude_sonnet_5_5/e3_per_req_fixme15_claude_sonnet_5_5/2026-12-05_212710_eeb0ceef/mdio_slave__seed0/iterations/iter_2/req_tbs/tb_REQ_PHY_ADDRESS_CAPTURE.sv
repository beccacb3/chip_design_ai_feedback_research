module tb_REQ_PHY_ADDRESS_CAPTURE;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  tri1 mdio;
  reg mval, moe;
  assign mdio = moe ? mval : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  reg seen_r, seen_w;
  reg [4:0] addr_r, addr_w;

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // Fine-grained sampling of outputs
  always begin
    #10;
    if (reg_read === 1'b1) begin seen_r = 1; addr_r = reg_addr; end
    if (reg_write === 1'b1) begin seen_w = 1; addr_w = reg_addr; end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      moe = 1; mval = b;
    end
  endtask

  task frame(input [1:0] op, input [4:0] phy, input [4:0] ra);
    integer i;
    reg [15:0] d;
    begin
      d = 16'hA55A;
      for (i = 0; i < 4; i = i + 1) bit_out(1'b1); // idle high
      seen_r = 0; seen_w = 0;
      for (i = 0; i < 32; i = i + 1) bit_out(1'b1);
      bit_out(0); bit_out(1);
      bit_out(op[1]); bit_out(op[0]);
      for (i = 4; i >= 0; i = i - 1) bit_out(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      if (op == 2'b01) begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end else begin
        // read: master releases bus at turnaround
        @(negedge mdc); moe = 0;
        for (i = 0; i < 17; i = i + 1) @(negedge mdc);
      end
      @(negedge mdc); moe = 1; mval = 1;
      repeat (6) @(negedge mdc);
    end
  endtask

  task do_wr(input [4:0] phy, input [4:0] da, input [4:0] ra, input match);
    begin
      dev_addr = da;
      frame(2'b01, phy, ra);
      if (match) begin
        if (!seen_w) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write match no reg_write phy=%0h", phy);
        if (addr_w !== ra) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write reg_addr wrong");
      end else begin
        if (seen_w) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write mismatch asserted reg_write phy=%0h dev=%0h", phy, da);
      end
      if (seen_r) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_read asserted during write frame");
    end
  endtask

  task do_rd(input [4:0] phy, input [4:0] da, input [4:0] ra, input match);
    begin
      dev_addr = da;
      frame(2'b10, phy, ra);
      if (match) begin
        if (!seen_r) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read match no reg_read phy=%0h", phy);
        if (addr_r !== ra) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read reg_addr wrong");
      end else begin
        if (seen_r) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read mismatch asserted reg_read phy=%0h dev=%0h", phy, da);
      end
      if (seen_w) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_write asserted during read frame");
    end
  endtask

  integer k;
  reg [4:0] kk;
  reg [4:0] flip;
  initial begin
    reset = 1; moe = 1; mval = 1; dev_addr = 0; reg_din = 16'h1234;
    seen_r = 0; seen_w = 0; addr_r = 0; addr_w = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (4) @(negedge mdc);
    // warm-up frame (not checked)
    dev_addr = 5'h1F;
    frame(2'b01, 5'h00, 5'h00);
    // zero and all-ones addresses
    do_wr(5'h00, 5'h00, 5'h03, 1);
    do_rd(5'h00, 5'h00, 5'h05, 1);
    do_wr(5'h1F, 5'h1F, 5'h1A, 1);
    do_rd(5'h1F, 5'h1F, 5'h11, 1);
    // mismatches
    do_wr(5'h00, 5'h1F, 5'h03, 0);
    do_rd(5'h1F, 5'h00, 5'h03, 0);
    do_wr(5'h15, 5'h0A, 5'h07, 0);
    do_rd(5'h0A, 5'h15, 5'h07, 0);
    // single-bit differences
    for (k = 0; k < 5; k = k + 1) begin
      flip = 5'h1 << k;
      do_wr(5'h09 ^ flip, 5'h09, 5'h0C, 0);
      do_rd(5'h12 ^ flip, 5'h12, 5'h0C, 0);
    end
    // matches across addresses
    for (k = 0; k < 32; k = k + 5) begin
      kk = k;
      do_wr(kk, kk, kk + 5'h1, 1);
      do_rd(kk, kk, kk + 5'h2, 1);
    end
    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end

  initial begin
    #80000000;
    $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] timeout");
  end
endmodule

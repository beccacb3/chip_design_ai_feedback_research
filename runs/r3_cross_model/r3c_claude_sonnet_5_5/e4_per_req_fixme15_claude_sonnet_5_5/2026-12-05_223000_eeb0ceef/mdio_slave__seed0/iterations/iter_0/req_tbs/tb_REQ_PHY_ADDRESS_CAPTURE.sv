module tb_REQ_PHY_ADDRESS_CAPTURE;
  reg reset, mdc, mdio_drv, mdio_oe;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = mdio_oe ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr;
  reg [4:0] addr_at_rd, addr_at_wr;
  always @(posedge mdc) begin
    #1;
    if (reg_read) begin seen_rd = 1; addr_at_rd = reg_addr; end
    if (reg_write) begin seen_wr = 1; addr_at_wr = reg_addr; end
  end

  task sendbit(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_drv = b;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra);
    integer i;
    reg [31:0] hdr;
    begin
      seen_rd = 0; seen_wr = 0; addr_at_rd = 0; addr_at_wr = 0;
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      hdr = {2'b01, rd ? 2'b10 : 2'b01, pa, ra, 2'b00, 16'h0};
      for (i = 31; i >= 16; i = i - 1) begin
        if (i >= 18 || !rd) sendbit(hdr[i]);
        else begin
          // read TA: master releases
          @(negedge mdc); mdio_oe = 0;
        end
      end
      if (rd) begin
        for (i = 0; i < 17; i = i + 1) begin @(negedge mdc); mdio_oe = 0; end
      end else begin
        for (i = 0; i < 16; i = i + 1) sendbit(i[0]);
      end
      @(negedge mdc); mdio_oe = 0;
      repeat (4) @(negedge mdc);
    end
  endtask

  task run(input rd, input [4:0] pa, input [4:0] da, input [4:0] ra);
    begin
      dev_addr = da;
      frame(rd, pa, ra);
      if (pa == da) begin
        if (rd) begin
          if (!seen_rd) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read match pa=%0h no reg_read", pa);
          if (seen_wr) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] unexpected reg_write on read");
          if (addr_at_rd !== ra) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read reg_addr wrong");
        end else begin
          if (!seen_wr) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write match pa=%0h no reg_write", pa);
          if (seen_rd) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] unexpected reg_read on write");
          if (addr_at_wr !== ra) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write reg_addr wrong");
        end
      end else begin
        if (seen_rd || seen_wr)
          $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] mismatch pa=%0h da=%0h asserted read/write", pa, da);
      end
    end
  endtask

  integer k;
  initial begin
    reset = 1; mdio_oe = 0; mdio_drv = 0; dev_addr = 0; reg_din = 16'hA5C3;
    seen_rd = 0; seen_wr = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    // matches, incl. all zero and all one
    run(0, 5'h00, 5'h00, 5'h15);
    run(1, 5'h00, 5'h00, 5'h0A);
    run(0, 5'h1F, 5'h1F, 5'h03);
    run(1, 5'h1F, 5'h1F, 5'h1C);
    run(0, 5'h15, 5'h15, 5'h07);
    run(1, 5'h0A, 5'h0A, 5'h11);
    // mismatches
    run(0, 5'h05, 5'h04, 5'h01);
    run(1, 5'h05, 5'h04, 5'h01);
    run(0, 5'h00, 5'h10, 5'h02);
    run(1, 5'h10, 5'h00, 5'h02);
    run(0, 5'h1F, 5'h1E, 5'h02);
    run(1, 5'h1E, 5'h1F, 5'h02);
    // single-bit walk
    for (k = 0; k < 5; k = k + 1) begin
      run(0, 5'h1 << k, 5'h1 << k, 5'h12);
      run(1, 5'h1 << k, 5'h1 << k, 5'h0D);
      run(0, 5'h1 << k, ~(5'h1 << k), 5'h12);
    end
    // match after mismatch
    run(0, 5'h0C, 5'h0C, 5'h19);
    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end
endmodule

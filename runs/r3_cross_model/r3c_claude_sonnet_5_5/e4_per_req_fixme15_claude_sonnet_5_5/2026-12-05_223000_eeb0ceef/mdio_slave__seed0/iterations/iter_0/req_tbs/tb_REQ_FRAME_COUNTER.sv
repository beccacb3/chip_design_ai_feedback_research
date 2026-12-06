module tb_REQ_FRAME_COUNTER;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  reg mdio_drv, mdio_oe;
  assign mdio = mdio_oe ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_w, seen_r;
  reg [15:0] rd_bits;
  reg [4:0] seen_addr;
  reg [15:0] seen_dout;

  always @(posedge mdc) begin
    if (reg_write) begin seen_w = 1; seen_addr = reg_addr; seen_dout = reg_dout; end
    if (reg_read) begin seen_r = 1; seen_addr = reg_addr; end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_drv = b;
    end
  endtask

  task frame(input rd, input [4:0] phy, input [4:0] rg, input [15:0] d);
    integer i;
    begin
      seen_w = 0; seen_r = 0;
      for (i = 0; i < 32; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);
      if (rd) begin bit_out(1); bit_out(0); end
      else begin bit_out(0); bit_out(1); end
      for (i = 4; i >= 0; i = i - 1) bit_out(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(rg[i]);
      if (rd) begin
        bit_out(1'b1);
        @(negedge mdc); mdio_oe = 0;
        rd_bits = 0;
        for (i = 0; i < 16; i = i + 1) begin
          @(posedge mdc); #10;
          rd_bits = {rd_bits[14:0], mdio};
        end
      end else begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end
      @(negedge mdc); mdio_oe = 0;
      repeat (4) @(negedge mdc);
    end
  endtask

  initial begin
    mdio_oe = 0; mdio_drv = 0; reset = 1; dev_addr = 5'h09;
    reg_din = 16'hA5C3; seen_w = 0; seen_r = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (4) @(negedge mdc);
    // counter disabled while idle
    if (reg_read !== 1'b0 || reg_write !== 1'b0)
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] strobes active while idle");
    // write frame
    frame(0, 5'h09, 5'h15, 16'h1234);
    if (!seen_w) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no write strobe at terminal count");
    if (seen_addr !== 5'h15) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write reg addr wrong");
    if (seen_dout !== 16'h1234) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write data wrong");
    if (seen_r) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected read in write frame");
    // read frame
    frame(1, 5'h09, 5'h0A, 16'h0);
    if (!seen_r) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] no read strobe at terminal count");
    if (seen_addr !== 5'h0A) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read reg addr wrong");
    if (seen_w) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] unexpected write in read frame");
    // mismatched phy: counter returns to idle, no strobes
    frame(0, 5'h12, 5'h03, 16'hBEEF);
    if (seen_w || seen_r) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] strobe on PHY mismatch");
    frame(1, 5'h12, 5'h03, 16'h0);
    if (seen_w || seen_r) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] strobe on PHY mismatch read");
    // recovery: counter reset, next frames work
    frame(0, 5'h09, 5'h1F, 16'hCAFE);
    if (!seen_w || seen_addr !== 5'h1F || seen_dout !== 16'hCAFE)
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write after error frame failed");
    frame(1, 5'h09, 5'h01, 16'h0);
    if (!seen_r || seen_addr !== 5'h01)
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read after write failed");
    $display("PASS: [REQ_FRAME_COUNTER]");
    $finish;
  end
endmodule

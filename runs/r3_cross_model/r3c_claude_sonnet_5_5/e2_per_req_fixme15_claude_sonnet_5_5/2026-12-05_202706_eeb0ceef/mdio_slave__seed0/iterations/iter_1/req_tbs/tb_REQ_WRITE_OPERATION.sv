module tb_REQ_WRITE_OPERATION;
  reg reset = 1, mdc = 0, drv = 0, mdio_o = 1;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'h0;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drv ? mdio_o : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  reg seen;
  reg [15:0] seen_data;
  reg [4:0] seen_addr;
  reg zbad;
  reg track;
  reg rdseen;

  always #5 mdc = ~mdc;

  always @(posedge mdc) if (track) begin
    #1;
    if (reg_write === 1'b1) begin
      seen = 1; seen_data = reg_dout; seen_addr = reg_addr;
    end
    if (reg_read === 1'b1) rdseen = 1;
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      drv = 1; mdio_o = b;
    end
  endtask

  task frame(input [4:0] pa, input [4:0] ra, input t1, input t2,
             input [15:0] d, input expect_wr);
    integer i;
    begin
      seen = 0; rdseen = 0; zbad = 0; track = 1;
      for (i = 0; i < 34; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);   // ST=01
      bit_out(0); bit_out(1);   // OP=01 write
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      bit_out(t1);
      bit_out(t2);
      for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      @(negedge mdc);
      drv = 0;
      repeat (4) @(negedge mdc);
      track = 0;
      if (expect_wr) begin
        if (!seen) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted");
        if (seen_data !== d) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch %h vs %h", seen_data, d);
        if (seen_addr !== ra) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch");
      end else begin
        if (seen) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected reg_write");
      end
      if (rdseen) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read during write");
      // idle gap
      drv = 1; mdio_o = 1;
      repeat (3) @(negedge mdc);
      drv = 0;
    end
  endtask

  // driver disabled check: slave must not drive mdio during write frame
  always @(posedge mdc) if (track) begin
    #2;
    if (!drv && mdio !== 1'bz && track) zbad = 1;
  end

  integer k;
  reg [15:0] pats [0:7];
  initial begin
    track = 0; seen = 0; rdseen = 0; zbad = 0;
    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5A5;
    pats[3] = 16'h5A5A; pats[4] = 16'h8000; pats[5] = 16'h0001;
    pats[6] = 16'h1234; pats[7] = 16'hBEEF;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    for (k = 0; k < 8; k = k + 1)
      frame(dev_addr, k[4:0] + 5'd3, 1'b1, 1'b0, pats[k], 1);
    if (zbad) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] mdio driven during write");
    // invalid turnaround bits
    frame(dev_addr, 5'h05, 1'b0, 1'b0, 16'hCAFE, 0);
    frame(dev_addr, 5'h06, 1'b1, 1'b1, 16'hCAFE, 0);
    frame(dev_addr, 5'h07, 1'b0, 1'b1, 16'hCAFE, 0);
    // address mismatch
    frame(5'h12, 5'h08, 1'b1, 1'b0, 16'hDEAD, 0);
    // valid again after invalid
    frame(dev_addr, 5'h1F, 1'b1, 1'b0, 16'h0F0F, 1);
    if (zbad) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] mdio driven during write");
    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end
endmodule

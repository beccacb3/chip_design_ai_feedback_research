module tb_REQ_REG_ADDRESS_CAPTURE;
  reg reset, mdc, mdio_drv, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task bit_send(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task frame(input is_read, input [4:0] pa, input [4:0] ra);
    integer i;
    reg [4:0] p, r;
    begin
      p = pa; r = ra;
      for (i = 0; i < 32; i = i + 1) bit_send(1);
      bit_send(0); bit_send(1);
      if (is_read) begin bit_send(1); bit_send(0); end
      else begin bit_send(0); bit_send(1); end
      for (i = 4; i >= 0; i = i - 1) bit_send(p[i]);
      for (i = 4; i >= 0; i = i - 1) bit_send(r[i]);
      // check shortly after the last address bit has been sampled
      @(posedge mdc); #10;
      @(negedge mdc);
      if (is_read) mdio_en = 0; else begin mdio_en = 1; mdio_drv = 1; end
      @(negedge mdc);
      if (is_read) mdio_en = 0; else begin mdio_en = 1; mdio_drv = 0; end
      #20;
      if (reg_addr !== ra)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr %h expected %h (read=%0d)", reg_addr, ra, is_read);
      for (i = 0; i < 16; i = i + 1) begin
        @(negedge mdc);
        if (!is_read) begin mdio_en = 1; mdio_drv = i[0]; end
      end
      @(posedge mdc); #10;
      if (reg_addr !== ra)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr changed late %h expected %h", reg_addr, ra);
      @(negedge mdc);
      mdio_en = 0;
    end
  endtask

  task do_reset;
    begin
      mdio_en = 0; reset = 1;
      repeat (4) @(negedge mdc);
      reset = 0;
      repeat (2) @(negedge mdc);
    end
  endtask

  integer k;
  reg [4:0] vals [0:7];
  initial begin
    reset = 1; mdio_en = 0; mdio_drv = 0; dev_addr = 5'h0A; reg_din = 16'hA5C3;
    vals[0] = 5'h00; vals[1] = 5'h1F; vals[2] = 5'h0F; vals[3] = 5'h10;
    vals[4] = 5'h15; vals[5] = 5'h0A; vals[6] = 5'h01; vals[7] = 5'h1E;
    for (k = 0; k < 8; k = k + 1) begin
      do_reset; frame(1, dev_addr, vals[k]);
      do_reset; frame(0, dev_addr, vals[k]);
    end
    // back-to-back frames without reset
    frame(1, dev_addr, 5'h00);
    frame(0, dev_addr, 5'h1F);
    frame(1, dev_addr, 5'h12);
    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    $finish;
  end

  initial begin
    #50000000;
    $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] timeout");
  end
endmodule

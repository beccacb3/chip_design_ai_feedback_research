module tb_REQ_READ_OPERATION;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg mdio_drv, mdio_en;
  tri1 mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // drive a master bit, changing on falling edge
  task mbit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task frame(input [4:0] pa, input [4:0] ra, input [15:0] data, input expect_drive);
    integer i;
    reg seen_read;
    reg [15:0] exp;
    begin
      exp = data; seen_read = 0;
      reg_din = data;
      for (i = 0; i < 32; i = i + 1) mbit(1);
      mbit(0); mbit(1);
      mbit(1); mbit(0);
      for (i = 4; i >= 0; i = i - 1) mbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) mbit(ra[i]);
      // turnaround bit 1: master releases
      @(negedge mdc); mdio_en = 0;
      // turnaround bit 2: slave drives 0
      @(negedge mdc);
      if (expect_drive) begin
        if (mdio !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] turnaround bit not driven low");
      end else begin
        if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] slave drove line on address mismatch");
      end
      for (i = 15; i >= 0; i = i - 1) begin
        @(negedge mdc);
        if (reg_read === 1'b1) seen_read = 1;
        if (expect_drive) begin
          if (mdio !== exp[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] data bit %0d mismatch", i);
        end else begin
          if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver active when idle");
        end
      end
      if (expect_drive && !seen_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read never asserted");
      if (!expect_drive && seen_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted on mismatch");
      repeat (3) @(negedge mdc);
      if (reg_read !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read stuck after completion");
      if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver not released after completion");
    end
  endtask

  integer k;
  reg [15:0] vals [0:3];
  initial begin
    vals[0] = 16'h0000; vals[1] = 16'hFFFF; vals[2] = 16'hA5C3; vals[3] = 16'h1234;
    mdio_en = 0; mdio_drv = 1; reset = 1; dev_addr = 5'h09; reg_din = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);
    if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver enabled while idle");
    for (k = 0; k < 4; k = k + 1) begin
      frame(5'h09, 5'h05 + k, vals[k], 1);
      mdio_en = 1; mdio_drv = 1;
    end
    frame(5'h0A, 5'h03, 16'hFFFF, 0);
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] timeout");
  end
endmodule

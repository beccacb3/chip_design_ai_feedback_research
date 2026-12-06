module tb_REQ_WRITE_OPERATION;
  reg reset, mdc, mdio_drv, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  tri1 mdio;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg [15:0] exp_data;
  reg [4:0] exp_reg;
  reg saw_write;
  reg watch;
  reg bad_write;

  always @(posedge mdc) begin
    #10;
    if (watch && reg_write === 1'b1) begin
      saw_write = 1;
      if (reg_dout !== exp_data)
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch %h exp %h", reg_dout, exp_data);
      if (reg_addr !== exp_reg)
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch");
    end
    if (watch && reg_write === 1'bx)
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write is X");
  end

  task bitx(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task frame(input [4:0] pa, input [4:0] ra, input [1:0] ta,
             input [15:0] d, input expect_write);
    integer i;
    begin
      saw_write = 0;
      exp_data = d; exp_reg = ra;
      watch = 0;
      for (i = 0; i < 32; i = i + 1) bitx(1);
      bitx(0); bitx(1);
      bitx(0); bitx(1);
      for (i = 4; i >= 0; i = i - 1) bitx(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bitx(ra[i]);
      bitx(ta[1]);
      @(negedge mdc);
      #1;
      if (ta == 2'b10 && mdio !== mdio_drv && 0) ;
      bitx(ta[0]);
      watch = 1;
      for (i = 15; i >= 0; i = i - 1) begin
        bitx(d[i]);
        @(posedge mdc); #20;
        if (mdio !== d[i])
          $fatal(1, "FAIL: [REQ_WRITE_OPERATION] slave drove mdio during write");
      end
      @(negedge mdc);
      mdio_en = 0;
      repeat (6) @(posedge mdc);
      #20;
      if (expect_write && !saw_write)
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted");
      if (!expect_write && saw_write)
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected reg_write");
      watch = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  integer k;
  reg [15:0] pats [0:5];

  initial begin
    mdio_en = 0; mdio_drv = 1; watch = 0; saw_write = 0;
    exp_data = 0; exp_reg = 0;
    dev_addr = 5'h05; reg_din = 16'hA5A5; reset = 1;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5C3;
    pats[3] = 16'h1234; pats[4] = 16'h8001; pats[5] = 16'h0F0F;
    for (k = 0; k < 6; k = k + 1)
      frame(5'h05, 5'h0A + k, 2'b10, pats[k], 1);

    // invalid turnaround cases
    frame(5'h05, 5'h03, 2'b00, 16'hBEEF, 0);
    frame(5'h05, 5'h03, 2'b11, 16'hBEEF, 0);
    frame(5'h05, 5'h03, 2'b01, 16'hBEEF, 0);

    // wrong device address
    frame(5'h06, 5'h03, 2'b10, 16'hCAFE, 0);

    // valid write still works afterwards
    frame(5'h05, 5'h1F, 2'b10, 16'h55AA, 1);

    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end
endmodule

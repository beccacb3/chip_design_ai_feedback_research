module tb_REQ_READ_OPERATION;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg drv, oe;
  tri1 mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = oe ? drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_read;
  always @(posedge mdc) if (reg_read === 1'b1) seen_read <= 1;

  task automatic sendbit(input b);
    begin
      @(negedge mdc);
      oe = 1; drv = b;
    end
  endtask

  task automatic frame(input [4:0] pa, input [4:0] ra, input [15:0] d, input match);
    integer i;
    reg [15:0] got;
    begin
      reg_din = d;
      seen_read = 0;
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1);
      sendbit(1); sendbit(0);
      for (i = 4; i >= 0; i = i - 1) sendbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(ra[i]);
      // turnaround: master releases
      @(negedge mdc); oe = 0;
      @(negedge mdc);
      got = 0;
      for (i = 15; i >= 0; i = i - 1) begin
        @(posedge mdc); #1;
        @(negedge mdc);
        if (match) begin
          got[i] = mdio;
        end
      end
      if (match) begin
        if (!seen_read)
          $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted");
        if (got !== d)
          $fatal(1, "FAIL: [REQ_READ_OPERATION] data mismatch got %h exp %h", got, d);
      end else begin
        if (seen_read)
          $fatal(1, "FAIL: [REQ_READ_OPERATION] read on addr mismatch");
      end
      repeat (3) @(negedge mdc);
      if (mdio !== 1'b1)
        $fatal(1, "FAIL: [REQ_READ_OPERATION] driver not released after frame");
    end
  endtask

  integer k;
  reg [15:0] pats [0:4];
  initial begin
    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5C3;
    pats[3] = 16'h8001; pats[4] = 16'h1234;
    oe = 0; drv = 0; reset = 1; dev_addr = 5'h09; reg_din = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (3) @(negedge mdc);
    if (mdio !== 1'b1)
      $fatal(1, "FAIL: [REQ_READ_OPERATION] driver enabled while idle");
    for (k = 0; k < 5; k = k + 1) begin
      frame(5'h09, k[4:0] + 5'h3, pats[k], 1);
      if (reg_write === 1'b1)
        $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_write during read");
    end
    frame(5'h0A, 5'h01, 16'h0000, 0);
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end
endmodule

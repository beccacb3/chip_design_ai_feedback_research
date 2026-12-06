module tb_REQ_ADDRESS_MISMATCH_IGNORE;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'h06;
  reg [15:0] reg_din = 16'hBEEF;
  reg mdio_o = 1, mdio_oe = 0;
  wire mdio = mdio_oe ? mdio_o : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  integer bad_rw;
  reg [15:0] dout_before;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #5 mdc = ~mdc;

  always @(negedge mdc) if (!reset && bad_rw == 1) begin
    if (reg_read !== 1'b0 && reg_read !== 1'bx) begin end
  end

  task fail(input [255:0] m);
    begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %0s", m);
    end
  endtask

  // check strobes low (monitored flag)
  reg monitor = 0;
  always @(posedge mdc) if (monitor) begin
    #2;
    if (reg_read === 1'b1) fail("reg_read asserted on mismatch");
    if (reg_write === 1'b1) fail("reg_write asserted on mismatch");
  end

  task sendbit(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_o = b;
    end
  endtask

  task frame(input [1:0] op, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) sendbit(1);
      sendbit(0); sendbit(1);
      sendbit(op[1]); sendbit(op[0]);
      for (i = 4; i >= 0; i = i - 1) sendbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) sendbit(ra[i]);
      if (op == 2'b01) begin
        sendbit(1); sendbit(0);
        for (i = 15; i >= 0; i = i - 1) sendbit(d[i]);
      end else begin
        // read: master releases the bus
        @(negedge mdc); mdio_oe = 0;
        @(negedge mdc);
        for (i = 15; i >= 0; i = i - 1) begin
          @(negedge mdc);
          #1;
          if (mdio !== 1'bz) fail("mdio driven on mismatched read");
        end
      end
      @(negedge mdc); mdio_oe = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  integer k;
  initial begin
    bad_rw = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    // mismatch write
    dout_before = reg_dout;
    monitor = 1;
    frame(2'b01, 5'h09, 5'h03, 16'hA5C3);
    monitor = 0;
    if (reg_dout !== dout_before && dout_before !== 16'hxxxx)
      fail("reg_dout captured on mismatched write");

    // mismatch read
    monitor = 1;
    frame(2'b10, 5'h11, 5'h04, 16'h0);
    monitor = 0;

    // several other mismatching addresses (write)
    for (k = 0; k < 32; k = k + 7) begin
      if (k[4:0] != dev_addr) begin
        monitor = 1;
        frame(2'b01, k[4:0], 5'h1F, 16'hFFFF);
        monitor = 0;
        if (reg_dout === 16'hFFFF) fail("data captured on mismatch");
      end
    end

    // recovery: matching write must work
    begin : rec
      reg seen;
      seen = 0;
      fork
        begin : mon
          repeat (120) begin
            @(posedge mdc); #2;
            if (reg_write === 1'b1) seen = 1;
          end
        end
        frame(2'b01, dev_addr, 5'h05, 16'h1234);
      join
      if (!seen) fail("no reg_write on matching frame after mismatch");
      if (reg_dout !== 16'h1234) fail("matching write data not captured after mismatch");
      if (reg_addr !== 5'h05) fail("reg_addr wrong after matching frame");
    end

    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end
endmodule

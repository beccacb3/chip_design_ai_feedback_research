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

  reg        watch;
  reg        saw_write;
  reg [15:0] last_dout;
  reg [4:0]  last_addr;

  // Continuous monitor: sample at both clock edges (+20ns)
  always @(mdc) begin
    #20;
    if (watch && reg_write === 1'b1) begin
      saw_write = 1;
      last_dout = reg_dout;
      last_addr = reg_addr;
    end
  end

  task bitx(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task do_reset;
    begin
      mdio_en = 0;
      @(negedge mdc);
      reset = 1;
      repeat (4) @(negedge mdc);
      reset = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  // check_mode: 0 = must write, 1 = must not write, 2 = observe only
  task frame(input [4:0] pa, input [4:0] ra, input [1:0] ta,
             input [15:0] d, input integer check_mode);
    integer i;
    begin
      do_reset;
      saw_write = 0; last_dout = 16'h0; last_addr = 5'h0;
      watch = 1;
      for (i = 0; i < 32; i = i + 1) bitx(1);
      bitx(0); bitx(1);            // start 01
      bitx(0); bitx(1);            // opcode 01 (write)
      for (i = 4; i >= 0; i = i - 1) bitx(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bitx(ra[i]);
      bitx(ta[1]);
      bitx(ta[0]);
      for (i = 15; i >= 0; i = i - 1) begin
        bitx(d[i]);
        @(posedge mdc); #20;
        if (mdio !== d[i])
          $fatal(1, "FAIL: [REQ_WRITE_OPERATION] slave drove mdio during write (bit %0d)", i);
      end
      @(negedge mdc);
      mdio_en = 0;
      repeat (40) @(posedge mdc);
      #30;
      watch = 0;
      if (check_mode == 0) begin
        if (!saw_write)
          $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for data %h", d);
        if (last_dout !== d)
          $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout %h expected %h", last_dout, d);
        if (last_addr !== ra)
          $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr %h expected %h", last_addr, ra);
      end else if (check_mode == 1) begin
        if (saw_write)
          $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected reg_write");
      end
      repeat (2) @(negedge mdc);
    end
  endtask

  integer k;
  reg [15:0] pats [0:7];

  initial begin
    mdio_en = 0; mdio_drv = 1; watch = 0; saw_write = 0;
    last_dout = 0; last_addr = 0;
    dev_addr = 5'h05; reg_din = 16'hA5A5; reset = 1;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    pats[0] = 16'h0000; pats[1] = 16'hFFFF; pats[2] = 16'hA5C3;
    pats[3] = 16'h1234; pats[4] = 16'h8001; pats[5] = 16'h0F0F;
    pats[6] = 16'h5555; pats[7] = 16'hAAAA;
    for (k = 0; k < 8; k = k + 1)
      frame(5'h05, 5'h0A + k, 2'b10, pats[k], 0);

    // invalid turnaround bits: observational only (spec does not define reaction)
    frame(5'h05, 5'h03, 2'b00, 16'hBEEF, 2);
    frame(5'h05, 5'h03, 2'b11, 16'hBEEF, 2);
    frame(5'h05, 5'h03, 2'b01, 16'hBEEF, 2);

    // wrong device address: frame ignored
    frame(5'h06, 5'h03, 2'b10, 16'hCAFE, 1);

    // valid write still works afterwards
    frame(5'h05, 5'h1F, 2'b10, 16'h55AA, 0);

    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end
endmodule

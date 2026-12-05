`timescale 1ns/1ps
module tb_REQ_RESET;
  reg reset, mdc;
  reg mdio_drv, mdio_en;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_RESET] %0s", msg);
    end
  endtask

  task bit_tx(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  task send_bits(input [31:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_tx(v[i]);
    end
  endtask

  task partial_frame;
    begin
      send_bits(32'hFFFFFFFF, 32);
      // start 01, read opcode 10, phy addr, reg addr
      send_bits({2'b01, 2'b10, 5'b00101, 5'b00011}, 14);
    end
  endtask

  task check_idle(input [255:0] msg);
    begin
      if (mdio !== 1'bz) fail(msg);
      if (reg_read !== 1'b0) fail(msg);
      if (reg_write !== 1'b0) fail(msg);
    end
  endtask

  task do_reset(input integer mode); // 0 release, 1 drive high, 2 drive low
    integer i;
    begin
      @(negedge mdc);
      reset = 1;
      if (mode == 0) mdio_en = 0;
      else begin mdio_en = 1; mdio_drv = (mode == 1); end
      repeat (4) @(negedge mdc);
      if (mode == 0) begin
        check_idle("outputs not idle during reset");
      end else begin
        if (reg_read !== 1'b0) fail("reg_read during reset");
        if (reg_write !== 1'b0) fail("reg_write during reset");
      end
      @(negedge mdc);
      reset = 0;
      mdio_en = 0;
      @(posedge mdc); #1;
      check_idle("outputs not idle after reset");
      // idle clocks with mdio high: no frame should start
      for (i = 0; i < 6; i = i+1) begin
        @(negedge mdc); mdio_en = 1; mdio_drv = 1;
        @(posedge mdc); #1;
        if (reg_read !== 1'b0) fail("reg_read after reset idle");
        if (reg_write !== 1'b0) fail("reg_write after reset idle");
      end
      @(negedge mdc); mdio_en = 0;
      #1;
      if (mdio !== 1'bz) fail("mdio not Z after reset idle");
    end
  endtask

  integer m;
  initial begin
    reset = 1; mdio_en = 0; mdio_drv = 0;
    dev_addr = 5'b00101; reg_din = 16'hA5C3;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    for (m = 0; m < 3; m = m+1) begin
      partial_frame;
      do_reset(m);
      // second reset mid-frame again after a new partial frame
      partial_frame;
      do_reset(m);
    end

    // reset in the middle of read data phase (DUT may drive mdio)
    send_bits(32'hFFFFFFFF, 32);
    send_bits({2'b01, 2'b10, 5'b00101, 5'b00001, 2'b10}, 16);
    repeat (5) @(negedge mdc);
    mdio_en = 0;
    reset = 1;
    repeat (3) @(negedge mdc);
    #1;
    if (mdio !== 1'bz) fail("mdio driven during reset in read phase");
    if (reg_read !== 1'b0) fail("reg_read set during reset in read phase");
    if (reg_write !== 1'b0) fail("reg_write set during reset in read phase");
    reset = 0;
    repeat (3) @(negedge mdc);
    check_idle("not idle after reset from read phase");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule

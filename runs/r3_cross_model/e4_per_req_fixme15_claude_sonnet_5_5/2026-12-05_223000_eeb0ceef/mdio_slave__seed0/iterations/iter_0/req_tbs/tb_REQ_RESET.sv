module tb_REQ_RESET;
  reg reset, mdc;
  reg mdio_drv, mdio_oe;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  assign mdio = mdio_oe ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task automatic bit_send(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_drv = b;
    end
  endtask

  task automatic check_idle(input [255:0] tag);
    begin
      if (reg_read !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reg_read not deasserted");
      if (reg_write !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reg_write not deasserted");
    end
  endtask

  task automatic check_released;
    begin
      mdio_oe = 0;
      #1;
      if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z after reset");
    end
  endtask

  // mode: 0 plain, 1 mdio high, 2 mdio low
  task automatic do_scn(input integer mode);
    integer i;
    begin
      // partial frame: preamble, start, read opcode, matching phy addr
      for (i = 0; i < 32; i = i + 1) bit_send(1);
      bit_send(0); bit_send(1); bit_send(1); bit_send(0);
      for (i = 0; i < 5; i = i + 1) bit_send(dev_addr[4-i]);
      for (i = 0; i < 3; i = i + 1) bit_send(i[0]);
      // assert reset on negedge
      @(negedge mdc);
      reset = 1;
      if (mode == 1) begin mdio_oe = 1; mdio_drv = 1; end
      else if (mode == 2) begin mdio_oe = 1; mdio_drv = 0; end
      else mdio_oe = 0;
      for (i = 0; i < 4; i = i + 1) begin
        @(posedge mdc); #5;
        check_idle("rst");
        if (mdio !== ((mode == 1) ? 1'b1 : (mode == 2) ? 1'b0 : 1'bz))
          $fatal(1, "FAIL: [REQ_RESET] mdio driven by slave during reset");
      end
      @(negedge mdc);
      reset = 0;
      mdio_oe = 0;
      #1;
      check_released;
      check_idle("post");
      // idle ones must not start any operation
      for (i = 0; i < 40; i = i + 1) begin
        bit_send(1);
        @(posedge mdc); #5;
        check_idle("idle");
      end
      check_released;
    end
  endtask

  initial begin
    reset = 1; mdio_oe = 0; mdio_drv = 0;
    dev_addr = 5'h05; reg_din = 16'hA5C3;
    repeat (3) @(posedge mdc);
    @(negedge mdc);
    reset = 0;
    do_scn(0);
    do_scn(1);
    do_scn(2);
    // reset applied again from idle: stays idle
    @(negedge mdc); reset = 1;
    repeat (3) begin @(posedge mdc); #5; check_idle("r"); end
    @(negedge mdc); reset = 0;
    check_released;
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule

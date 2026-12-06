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

  task clk_bit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
      @(posedge mdc);
    end
  endtask

  task send_partial(input integer n);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) clk_bit(1'b1);
      clk_bit(0); clk_bit(1); clk_bit(1); clk_bit(0);
      for (i = 0; i < n; i = i + 1) clk_bit(i[0]);
    end
  endtask

  task check_idle(input [255:0] tag);
    begin
      if (reg_read !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reg_read not low %0s", tag);
      if (reg_write !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reg_write not low %0s", tag);
    end
  endtask

  // mode: 0 = release (Z), 1 = drive high, 2 = drive low
  task do_reset(input integer mode);
    integer k;
    begin
      @(negedge mdc);
      reset = 1;
      mdio_en = (mode != 0);
      mdio_drv = (mode == 1);
      for (k = 0; k < 3; k = k + 1) begin
        @(posedge mdc);
        #10;
        if (mode == 0) begin
          if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z during reset");
        end else if (mdio !== mdio_drv)
          $fatal(1, "FAIL: [REQ_RESET] DUT drives mdio during reset");
        if (k > 0) begin
          check_idle("in reset");
          if (reg_addr !== 5'd0) $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared");
          if (reg_dout !== 16'd0) $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared");
        end
      end
      @(negedge mdc);
      reset = 0;
      mdio_en = 0;
      repeat (3) begin
        @(posedge mdc);
        #10;
        if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z after reset");
        check_idle("after reset");
      end
    end
  endtask

  integer m, n;
  initial begin
    reset = 1; mdio_en = 0; mdio_drv = 0; dev_addr = 5'h05; reg_din = 16'hA5C3;
    repeat (3) @(posedge mdc);
    @(negedge mdc); reset = 0;
    repeat (2) @(posedge mdc);
    for (m = 0; m < 3; m = m + 1) begin
      for (n = 0; n < 3; n = n + 1) begin
        send_partial(n == 0 ? 3 : (n == 1 ? 8 : 14));
        do_reset(m);
      end
    end
    // reset in idle, then check
    do_reset(0);
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule

`timescale 1ns/1ps
module tb_REQ_PREAMBLE_DETECTION;
  reg reset = 1, mdc = 0;
  reg mdio_drv = 1, mdio_en = 1;
  wire mdio;
  assign mdio = mdio_en ? mdio_drv : 1'bz;
  reg [4:0] dev_addr = 5'h09;
  reg [15:0] reg_din = 16'hA5C3;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  integer seen_r, seen_w;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #5 mdc = ~mdc;

  always @(posedge mdc) begin
    #1;
    if (reg_read === 1'b1) seen_r = seen_r + 1;
    if (reg_write === 1'b1) seen_w = seen_w + 1;
  end

  task bit_send(input b);
    begin
      @(negedge mdc);
      mdio_drv = b;
    end
  endtask

  task do_reset;
    begin
      mdio_en = 1; mdio_drv = 1;
      @(negedge mdc); reset = 1;
      @(negedge mdc); @(negedge mdc);
      reset = 0;
    end
  endtask

  // npre ones, start s1 s0, opcode o1 o0, addresses, TA, data
  task frame(input integer npre, input s1, input s0, input o1, input o0,
             input [4:0] phy, input [4:0] rg);
    integer i;
    begin
      do_reset;
      seen_r = 0; seen_w = 0;
      for (i = 0; i < npre; i = i + 1) bit_send(1);
      bit_send(s1); bit_send(s0); bit_send(o1); bit_send(o0);
      for (i = 4; i >= 0; i = i - 1) bit_send(phy[i]);
      for (i = 4; i >= 0; i = i - 1) bit_send(rg[i]);
      if (o1 == 1'b0 && o0 == 1'b1) begin
        bit_send(1); bit_send(0);
        for (i = 15; i >= 0; i = i - 1) bit_send(i[0]);
      end else begin
        bit_send(1);
        mdio_en = 0;
        for (i = 0; i < 17; i = i + 1) @(negedge mdc);
      end
      mdio_en = 1;
      for (i = 0; i < 4; i = i + 1) bit_send(1);
    end
  endtask

  task expect_op(input rd);
    begin
      if (rd) begin
        if (seen_r == 0) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read not detected after valid preamble");
        if (seen_w != 0) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] spurious write on read frame");
      end else begin
        if (seen_w == 0) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write not detected after valid preamble");
        if (seen_r != 0) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] spurious read on write frame");
      end
    end
  endtask

  task expect_none(input [255:0] what);
    begin
      if (seen_r != 0 || seen_w != 0)
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] operation despite invalid frame");
    end
  endtask

  initial begin
    seen_r = 0; seen_w = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    // valid read: preamble, start 01, opcode 10
    frame(32, 0, 1, 1, 0, 5'h09, 5'h03);
    expect_op(1);
    // valid write: opcode 01
    frame(32, 0, 1, 0, 1, 5'h09, 5'h05);
    expect_op(0);
    // invalid second start bit (00 and 11)
    frame(32, 0, 0, 1, 0, 5'h09, 5'h03);
    expect_none("start00");
    frame(32, 1, 1, 1, 0, 5'h09, 5'h03);
    expect_none("start11");
    // start first bit one, second one -> no start
    frame(32, 1, 0, 0, 1, 5'h09, 5'h03);
    expect_none("start10");
    // invalid opcodes
    frame(32, 0, 1, 0, 0, 5'h09, 5'h03);
    expect_none("op00");
    frame(32, 0, 1, 1, 1, 5'h09, 5'h03);
    expect_none("op11");
    // address mismatch
    frame(32, 0, 1, 1, 0, 5'h0A, 5'h03);
    expect_none("addrmismatch");
    frame(32, 0, 1, 0, 1, 5'h0A, 5'h03);
    expect_none("addrmismatch w");
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] timeout");
  end
endmodule

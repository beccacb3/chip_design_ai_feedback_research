module tb_REQ_PREAMBLE_DETECTION;
  reg reset, mdc, mdio_r, drive;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drive ? mdio_r : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr, clr;
  initial begin seen_rd = 0; seen_wr = 0; end
  always @(posedge mdc or negedge mdc) begin
    if (reg_read === 1'b1) seen_rd = 1;
    if (reg_write === 1'b1) seen_wr = 1;
  end

  task bit_send(input b);
    begin
      @(negedge mdc);
      drive = 1; mdio_r = b;
    end
  endtask

  task send_frame(input integer npre, input [1:0] st, input [1:0] op,
                  input [4:0] pa, input [4:0] ra, input integer ndata);
    integer i;
    begin
      for (i = 0; i < npre; i = i + 1) bit_send(1);
      bit_send(st[1]); bit_send(st[0]);
      bit_send(op[1]); bit_send(op[0]);
      for (i = 4; i >= 0; i = i - 1) bit_send(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_send(ra[i]);
      for (i = 0; i < ndata; i = i + 1) begin
        if (i == 0) bit_send(1); else if (i == 1) bit_send(0); else bit_send(i[0]);
      end
    end
  endtask

  task idle_gap;
    integer i;
    begin
      for (i = 0; i < 4; i = i + 1) bit_send(1);
      @(negedge mdc); drive = 0;
      @(negedge mdc);
    end
  endtask

  task do_reset;
    begin
      @(negedge mdc); drive = 0; reset = 1;
      repeat (3) @(negedge mdc);
      reset = 0;
      @(negedge mdc);
    end
  endtask

  task expect_none(input [255:0] name);
    begin
      if (seen_rd || seen_wr)
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] unexpected op for %0s", name);
    end
  endtask

  task expect_op(input [255:0] name);
    begin
      if (!(seen_rd || seen_wr))
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] no op detected for %0s", name);
    end
  endtask

  task clear; begin seen_rd = 0; seen_wr = 0; end endtask

  initial begin
    reset = 0; drive = 0; mdio_r = 1; dev_addr = 5'h09; reg_din = 16'hA5C3;
    repeat (2) @(negedge mdc);
    do_reset;
    clear;
    // idle: no ops
    repeat (5) @(negedge mdc);
    expect_none("idle");

    // valid write frame
    clear;
    send_frame(32, 2'b01, 2'b01, 5'h09, 5'h03, 18);
    idle_gap;
    expect_op("valid write");
    if (seen_rd) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read asserted on write opcode");
    do_reset; clear;

    // valid read frame (stop driving after turnaround)
    send_frame(32, 2'b01, 2'b10, 5'h09, 5'h03, 0);
    @(negedge mdc); drive = 0;
    repeat (20) @(negedge mdc);
    expect_op("valid read");
    if (seen_wr) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write asserted on read opcode");
    do_reset; clear;

    // interrupted preamble
    send_frame(16, 2'b00, 2'b00, 5'h00, 5'h00, 0);
    clear;
    send_frame(10, 2'b01, 2'b01, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("interrupted preamble");
    do_reset; clear;

    // invalid second start bit (00)
    send_frame(32, 2'b00, 2'b01, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("start 00");
    do_reset; clear;

    // invalid opcode 00
    send_frame(32, 2'b01, 2'b00, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("opcode 00");
    do_reset; clear;

    // invalid opcode 11
    send_frame(32, 2'b01, 2'b11, 5'h09, 5'h03, 18);
    idle_gap;
    expect_none("opcode 11");
    do_reset; clear;

    // address mismatch
    send_frame(32, 2'b01, 2'b01, 5'h14, 5'h03, 18);
    idle_gap;
    expect_none("addr mismatch");

    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end
endmodule

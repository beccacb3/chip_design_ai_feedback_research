module tb_REQ_PREAMBLE_DETECTION;
  reg reset, mdc, drv_en, drv_val;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  wire mdio;
  assign mdio = drv_en ? drv_val : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr;
  reg [4:0] addr_at_strobe;
  always @(posedge mdc) begin
    #10;
    if (reg_read) begin seen_rd = 1; addr_at_strobe = reg_addr; end
    if (reg_write) begin seen_wr = 1; addr_at_strobe = reg_addr; end
  end
  always @(negedge mdc) begin
    #10;
    if (reg_read) seen_rd = 1;
    if (reg_write) seen_wr = 1;
  end

  task bit_send(input b);
    begin
      @(negedge mdc);
      drv_en = 1; drv_val = b;
    end
  endtask

  task send_bits(input [31:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_send(v[i]);
    end
  endtask

  // frame: pre ones, st, op, phy, reg, then TA+data
  task frame(input integer pre, input [1:0] st, input [1:0] op,
             input [4:0] phy, input [4:0] ra, input rd);
    integer i;
    begin
      seen_rd = 0; seen_wr = 0;
      for (i = 0; i < pre; i = i+1) bit_send(1);
      send_bits({30'd0, st}, 2);
      send_bits({30'd0, op}, 2);
      send_bits({27'd0, phy}, 5);
      send_bits({27'd0, ra}, 5);
      if (rd) begin
        bit_send(1'b0); // release after TA first bit
        @(negedge mdc); drv_en = 0;
        for (i = 0; i < 16; i = i+1) @(negedge mdc);
      end else begin
        send_bits(32'h2, 2);
        send_bits(32'hA5C3, 16);
      end
      @(negedge mdc); drv_en = 0;
      repeat (4) @(negedge mdc);
    end
  endtask

  task idle_ones;
    begin
      repeat (3) @(negedge mdc);
    end
  endtask

  task expect_none(input [255:0] name);
    begin
      if (seen_rd || seen_wr)
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] unexpected strobe: %0s", name);
    end
  endtask

  integer i;
  initial begin
    reset = 1; drv_en = 0; drv_val = 1; dev_addr = 5'h09; reg_din = 16'h1234;
    seen_rd = 0; seen_wr = 0; addr_at_strobe = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    repeat (2) @(negedge mdc);

    // valid read
    frame(32, 2'b01, 2'b10, 5'h09, 5'h15, 1);
    if (!seen_rd) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] valid read not detected");
    if (seen_wr) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write strobe on read");
    if (addr_at_strobe !== 5'h15) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read reg_addr wrong");

    // valid write
    frame(32, 2'b01, 2'b01, 5'h09, 5'h0A, 0);
    if (!seen_wr) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] valid write not detected");
    if (seen_rd) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] read strobe on write");
    if (addr_at_strobe !== 5'h0A) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write reg_addr wrong");

    // invalid start bits
    frame(32, 2'b11, 2'b10, 5'h09, 5'h15, 1);
    expect_none("start 11 read");
    frame(32, 2'b00, 2'b01, 5'h09, 5'h15, 0);
    expect_none("start 00 write");
    frame(32, 2'b10, 2'b10, 5'h09, 5'h15, 1);
    expect_none("start 10 read");

    // invalid opcodes
    frame(32, 2'b01, 2'b00, 5'h09, 5'h15, 1);
    expect_none("opcode 00 read");
    frame(32, 2'b01, 2'b11, 5'h09, 5'h15, 0);
    expect_none("opcode 11 write");

    // interrupted preamble: short ones then zeros
    seen_rd = 0; seen_wr = 0;
    for (i = 0; i < 20; i = i+1) bit_send(1);
    for (i = 0; i < 60; i = i+1) bit_send(0);
    drv_en = 0;
    repeat (4) @(negedge mdc);
    expect_none("interrupted preamble");

    // short preamble full frame body
    frame(10, 2'b01, 2'b10, 5'h09, 5'h15, 1);
    expect_none("short preamble read");

    // address mismatch
    frame(32, 2'b01, 2'b10, 5'h12, 5'h15, 1);
    expect_none("addr mismatch");

    // recovery: valid frame still works
    frame(32, 2'b01, 2'b10, 5'h09, 5'h03, 1);
    if (!seen_rd) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] recovery read not detected");

    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end
endmodule

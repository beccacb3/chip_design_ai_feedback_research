`timescale 1ns/1ps
module tb;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg master_oe, master_val;
  wire mdio = master_oe ? master_val : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  tri mdio_t;
  assign mdio_t = mdio;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio_t), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // Event-based monitors: catch any assertion of reg_read/reg_write
  reg seen_rd = 0, seen_wr = 0;
  reg [4:0] last_wr_addr, last_rd_addr;
  reg [15:0] last_wr_data;
  always @(reg_read) if (reg_read === 1'b1) begin seen_rd = 1; last_rd_addr = reg_addr; end
  always @(reg_write) if (reg_write === 1'b1) begin seen_wr = 1; end
  // capture write info while reg_write is high (sample at each edge)
  always @(mdc) if (reg_write === 1'b1) begin last_wr_addr = reg_addr; last_wr_data = reg_dout; end

  task bit_out(input b);
    begin
      @(negedge mdc);
      master_oe = 1; master_val = b;
    end
  endtask

  task release_bit;
    begin
      @(negedge mdc);
      master_oe = 0;
    end
  endtask

  task send_head(input [1:0] op, input [4:0] pa, input [4:0] ra);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);
      bit_out(op[1]); bit_out(op[0]);
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
    end
  endtask

  task do_write(input [4:0] pa, input [4:0] ra, input [15:0] d, input expect_ok);
    integer i;
    begin
      seen_rd = 0; seen_wr = 0;
      send_head(2'b01, pa, ra);
      bit_out(1); bit_out(0);
      for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      release_bit;
      repeat (6) @(negedge mdc);
      if (expect_ok) begin
        if (!seen_wr) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted");
        if (last_wr_addr !== ra) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch");
        if (last_wr_data !== d) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch");
        if (seen_rd) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read asserted in write");
      end else begin
        if (seen_wr || seen_rd) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] control asserted on mismatch");
      end
      if (mdio_t !== 1'bz) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] driver enabled in write");
    end
  endtask

  task do_read(input [4:0] pa, input [4:0] ra, input [15:0] d, input expect_ok);
    integer i, o, j;
    reg [31:0] tr;
    reg drove, match;
    begin
      seen_rd = 0; seen_wr = 0; drove = 0; tr = 0;
      reg_din = d;
      send_head(2'b10, pa, ra);
      bit_out(1);      // first turnaround bit (master)
      release_bit;     // second turnaround bit: slave takes bus
      for (i = 0; i < 28; i = i + 1) begin
        @(posedge mdc); #10;
        tr[i] = (mdio_t === 1'b1);
        if (mdio_t !== 1'bz) drove = 1;
      end
      if (expect_ok) begin
        if (!seen_rd) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted");
        if (last_rd_addr !== ra) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch on read");
        if (!drove) $fatal(1, "FAIL: [REQ_READ_OPERATION] slave never drove mdio");
        match = 0;
        for (o = 0; o < 10; o = o + 1) begin
          begin : chk
            reg ok;
            ok = 1;
            for (j = 0; j < 16; j = j + 1)
              if (tr[o+j] !== d[15-j]) ok = 0;
            if (ok) match = 1;
          end
        end
        if (!match) begin
          $display("trace=%b d=%b", tr, d);
          $fatal(1, "FAIL: [REQ_READ_OPERATION] read data mismatch");
        end
        if (seen_wr) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_write asserted in read");
      end else begin
        if (seen_rd || seen_wr) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] read asserted on mismatch");
        if (drove) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] driving on mismatch");
      end
      repeat (4) @(negedge mdc);
      if (mdio_t !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver not disabled after read");
    end
  endtask

  integer k;
  initial begin
    reset = 1; master_oe = 0; master_val = 1; dev_addr = 5'h05; reg_din = 0;
    repeat (3) @(negedge mdc);
    if (mdio_t !== 1'bz) $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z in reset");
    reset = 0;
    repeat (2) @(negedge mdc);

    do_write(5'h05, 5'h00, 16'h0000, 1);
    do_write(5'h05, 5'h0A, 16'hFFFF, 1);
    do_write(5'h05, 5'h1F, 16'hA5C3, 1);
    do_read(5'h05, 5'h00, 16'h0000, 1);
    do_read(5'h05, 5'h11, 16'hFFFF, 1);
    do_read(5'h05, 5'h1F, 16'h96A5, 1);
    do_write(5'h06, 5'h03, 16'h1234, 0);
    do_read(5'h1A, 5'h03, 16'h1234, 0);

    // interrupted preamble then valid frame
    for (k = 0; k < 10; k = k + 1) bit_out(1);
    bit_out(0);
    do_write(5'h05, 5'h07, 16'h5A5A, 1);

    // reset mid-frame
    for (k = 0; k < 32; k = k + 1) bit_out(1);
    bit_out(0); bit_out(1); bit_out(0); bit_out(1);
    @(negedge mdc); reset = 1; master_oe = 1; master_val = 1;
    repeat (3) @(negedge mdc);
    if (reg_read !== 1'b0 || reg_write !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] controls not cleared");
    master_oe = 0;
    reset = 0;
    repeat (2) @(negedge mdc);
    do_write(5'h05, 5'h12, 16'hBEEF, 1);
    do_read(5'h05, 5'h12, 16'hCAFE, 1);

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #50000000;
    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] timeout");
  end
endmodule

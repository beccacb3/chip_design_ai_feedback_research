`timescale 1ns/1ps
module tb;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg oe, val;
  wire mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = oe ? val : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #10 mdc = ~mdc;

  reg seen_rd, seen_wr, seen_drive;
  reg [15:0] rdbits;
  integer rdcnt;
  reg collecting;

  always @(posedge mdc) begin
    if (reg_read) seen_rd <= 1;
    if (reg_write) seen_wr <= 1;
    if (!oe && mdio !== 1'bz && collecting) begin
      seen_drive <= 1;
      if (rdcnt < 16) begin
        rdbits <= {rdbits[14:0], mdio};
        rdcnt <= rdcnt + 1;
      end
    end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      oe = 1; val = b;
    end
  endtask

  task send_bits(input [31:0] v, input integer n);
    integer i;
    begin
      for (i = n-1; i >= 0; i = i-1) bit_out(v[i]);
    end
  endtask

  task do_reset;
    begin
      @(negedge mdc); oe = 0; reset = 1;
      repeat (3) @(negedge mdc);
      if (reg_read !== 1'b0 || reg_write !== 1'b0)
        $fatal(1, "FAIL: [REQ_RESET] read/write not low in reset");
      if (mdio !== 1'bz)
        $fatal(1, "FAIL: [REQ_RESET] mdio not high-Z in reset");
      reset = 0;
    end
  endtask

  task clear_flags;
    begin
      seen_rd = 0; seen_wr = 0; seen_drive = 0; rdcnt = 0; rdbits = 0; collecting = 0;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      clear_flags;
      send_bits(32'hFFFFFFFF, 32);
      send_bits(2'b01, 2);
      if (rd) send_bits(2'b10, 2); else send_bits(2'b01, 2);
      send_bits(pa, 5);
      send_bits(ra, 5);
      if (rd) begin
        bit_out(1'b1);           // master drives first TA bit
        @(negedge mdc); oe = 0;  // release
        collecting = 1;
        repeat (20) @(negedge mdc);
        collecting = 0;
      end else begin
        send_bits(2'b10, 2);
        send_bits(d, 16);
        @(negedge mdc); oe = 0;
        repeat (4) @(negedge mdc);
      end
    end
  endtask

  task chk_write(input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      frame(0, pa, ra, d);
      if (!seen_wr) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted");
      if (reg_dout !== d) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch");
      if (reg_addr !== ra) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch");
      if (seen_rd) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] unexpected read");
      if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] mdio driven");
    end
  endtask

  task chk_read(input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      reg_din = d;
      frame(1, pa, ra, d);
      if (!seen_rd) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted");
      if (!seen_drive) $fatal(1, "FAIL: [REQ_READ_OPERATION] mdio never driven");
      if (seen_wr) $fatal(1, "FAIL: [REQ_READ_OPERATION] unexpected write");
    end
  endtask

  task chk_ignore(input rd);
    begin
      frame(rd, dev_addr ^ 5'h15, 5'h3, 16'hA5A5);
      if (seen_rd || seen_wr)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] control asserted on mismatch");
      if (seen_drive)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] mdio driven on mismatch");
    end
  endtask

  integer k;
  initial begin
    reset = 0; oe = 0; val = 1; dev_addr = 5'h0A; reg_din = 0;
    clear_flags;
    do_reset;
    chk_write(5'h0A, 5'h00, 16'h0000);
    chk_write(5'h0A, 5'h0F, 16'hFFFF);
    chk_write(5'h0A, 5'h1F, 16'hA5C3);
    chk_read(5'h0A, 5'h00, 16'h0000);
    chk_read(5'h0A, 5'h11, 16'hFFFF);
    chk_read(5'h0A, 5'h1F, 16'h8001);
    chk_ignore(0);
    chk_ignore(1);
    // reset mid-frame
    clear_flags;
    send_bits(32'hFFFFFFFF, 32);
    send_bits(2'b01, 2);
    send_bits(2'b01, 2);
    send_bits(5'h0A, 5);
    do_reset;
    repeat (40) @(negedge mdc);
    if (seen_wr) $fatal(1, "FAIL: [REQ_RESET] write after reset mid-frame");
    // interrupted preamble
    clear_flags;
    send_bits(32'hFFFFFFFF, 20);
    bit_out(0);
    send_bits(32'hFFFFFFFF, 32);
    chk_write(5'h0A, 5'h05, 16'h1234);
    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_RESET] timeout");
  end
endmodule

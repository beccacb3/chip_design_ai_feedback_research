`timescale 1ns/1ps
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'b10110;
  reg [15:0] reg_din = 16'h0000;
  reg mdio_oe = 0, mdio_o = 0;
  tri1 mdio;
  assign mdio = mdio_oe ? mdio_o : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  always #10 mdc = ~mdc;

  integer bad_rw;
  integer wr_seen;
  reg monitor_on = 0;
  reg [15:0] dout_ref;

  // monitor on rising edge
  always @(posedge mdc) if (monitor_on) begin
    #1;
    if (reg_read === 1'b1 || reg_write === 1'b1) bad_rw = bad_rw + 1;
    if (reg_write === 1'b1) wr_seen = wr_seen + 1;
  end

  task send_bit(input b);
    begin
      @(negedge mdc);
      mdio_oe = 1; mdio_o = b;
    end
  endtask

  task release_bit;
    begin
      @(negedge mdc);
      mdio_oe = 0;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) send_bit(1);
      send_bit(0); send_bit(1);
      if (rd) begin send_bit(1); send_bit(0); end
      else begin send_bit(0); send_bit(1); end
      for (i = 4; i >= 0; i = i - 1) send_bit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) send_bit(ra[i]);
      if (rd) begin
        release_bit; release_bit;
        for (i = 0; i < 16; i = i + 1) begin
          release_bit;
          @(posedge mdc); #2;
          if (mdio !== 1'b1 && !(pa == dev_addr))
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] slave drove mdio on mismatched read");
        end
      end else begin
        send_bit(1); send_bit(0);
        for (i = 0; i < 16; i = i + 1) send_bit(1'b0);
      end
      release_bit;
      for (i = 0; i < 6; i = i + 1) release_bit;
    end
  endtask

  task run_mis(input rd, input [4:0] pa);
    begin
      bad_rw = 0;
      monitor_on = 1;
      frame(rd, pa, 5'b01101);
      @(negedge mdc);
      monitor_on = 0;
      if (bad_rw != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] read/write asserted on mismatch");
      if (reg_dout !== dout_ref)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_dout captured data on mismatch");
    end
  endtask

  integer k;
  initial begin
    bad_rw = 0; wr_seen = 0;
    repeat (3) @(negedge mdc);
    reset = 0;
    repeat (3) @(negedge mdc);
    dout_ref = reg_dout;
    // mismatch frames
    run_mis(1, 5'b00110);
    run_mis(0, 5'b00110);
    run_mis(1, 5'b10111);
    run_mis(0, 5'b10111);
    for (k = 0; k < 32; k = k + 1) begin
      if (k[4:0] != dev_addr) begin
        run_mis(k[0], k[4:0]);
      end
    end
    // recovery: matching write frame should work (sanity)
    wr_seen = 0; bad_rw = 0;
    monitor_on = 1;
    frame(0, dev_addr, 5'b00101);
    @(negedge mdc);
    monitor_on = 0;
    if (wr_seen == 0)
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write after mismatch not recognized");
    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end

  initial begin
    #50_000_000;
    $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] timeout");
  end
endmodule

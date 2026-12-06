`timescale 1ns/1ps
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
  reg reset = 1, mdc = 0;
  reg [4:0] dev_addr = 5'b10110;
  reg [15:0] reg_din = 16'hC3A5;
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

  integer bad_rw = 0;
  integer wr_seen = 0;
  integer rd_seen = 0;
  reg monitor_on = 0;
  reg mismatch_mode = 0;
  reg [15:0] dout_ref;

  // Continuous level-change monitor
  always @(reg_read or reg_write) if (monitor_on) begin
    if (reg_read === 1'b1) rd_seen = rd_seen + 1;
    if (reg_write === 1'b1) wr_seen = wr_seen + 1;
    if (mismatch_mode && (reg_read !== 1'b0 || reg_write !== 1'b0)) bad_rw = bad_rw + 1;
  end

  // Sample on both mdc edges
  always @(posedge mdc or negedge mdc) if (monitor_on) begin
    #3;
    if (reg_read === 1'b1) rd_seen = rd_seen + 1;
    if (reg_write === 1'b1) wr_seen = wr_seen + 1;
    if (mismatch_mode) begin
      if (reg_read !== 1'b0 || reg_write !== 1'b0) bad_rw = bad_rw + 1;
      if (!mdio_oe && mdio !== 1'b1)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] slave drove mdio on mismatched frame");
    end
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

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 34; i = i + 1) send_bit(i == 32 ? 1'b0 : 1'b1);
      // preamble 32 ones, then 0 (start bit1) ; fix: start = 01
      // handled below
    end
  endtask

  task frame2(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) send_bit(1'b1);
      send_bit(1'b0); send_bit(1'b1);
      if (rd) begin send_bit(1'b1); send_bit(1'b0); end
      else    begin send_bit(1'b0); send_bit(1'b1); end
      for (i = 4; i >= 0; i = i - 1) send_bit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) send_bit(ra[i]);
      if (rd) begin
        release_bit; release_bit;
        for (i = 0; i < 16; i = i + 1) release_bit;
      end else begin
        send_bit(1'b1); send_bit(1'b0);
        for (i = 15; i >= 0; i = i - 1) send_bit(d[i]);
      end
      release_bit;
      for (i = 0; i < 8; i = i + 1) release_bit;
    end
  endtask

  task run_mis(input rd, input [4:0] pa, input [15:0] d);
    begin
      bad_rw = 0; wr_seen = 0; rd_seen = 0;
      mismatch_mode = 1; monitor_on = 1;
      frame2(rd, pa, 5'b01101, d);
      @(negedge mdc);
      monitor_on = 0; mismatch_mode = 0;
      if (bad_rw != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] read/write asserted on mismatch");
      if (wr_seen != 0 || rd_seen != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] control seen on mismatch");
      if (reg_dout !== dout_ref)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_dout captured data on mismatch");
    end
  endtask

  task run_match_write(input [15:0] d);
    begin
      wr_seen = 0; rd_seen = 0; mismatch_mode = 0; monitor_on = 1;
      frame2(1'b0, dev_addr, 5'b00101, d);
      @(negedge mdc);
      monitor_on = 0;
      if (wr_seen == 0 && reg_dout !== d)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write not recognized");
      if (reg_dout !== d)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write data not captured");
    end
  endtask

  integer k;
  reg [4:0] pa_t;
  initial begin
    repeat (6) @(negedge mdc);
    reset = 0;
    repeat (4) @(negedge mdc);
    // Load known value via legal matching write
    run_match_write(16'hA5C3);
    dout_ref = 16'hA5C3;
    repeat (4) @(negedge mdc);
    // Single-bit-difference mismatches, read and write
    for (k = 0; k < 5; k = k + 1) begin
      pa_t = dev_addr ^ (5'b00001 << k);
      run_mis(1'b1, pa_t, 16'h5A5A);
      run_mis(1'b0, pa_t, 16'h5A5A);
    end
    // All other addresses
    for (k = 0; k < 32; k = k + 1) begin
      pa_t = k[4:0];
      if (pa_t != dev_addr) begin
        run_mis(1'b1, pa_t, 16'h1234);
        run_mis(1'b0, pa_t, 16'hFFFF);
      end
    end
    // Recovery: matching write with new data
    run_match_write(16'h0F1E);
    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end

  initial begin
    #50_000_000;
    $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] timeout");
  end
endmodule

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

  // Monitors (single sampler on each mdc posedge, plus level-change catch)
  integer wr_seen = 0, rd_seen = 0, drv_seen = 0;
  reg monitor_on = 0;
  reg mismatch_mode = 0;
  reg [15:0] dout_at_write;
  reg [4:0] addr_at_write;

  always @(posedge reg_write) if (monitor_on) begin
    wr_seen = wr_seen + 1;
    dout_at_write = reg_dout;
    addr_at_write = reg_addr;
  end
  always @(posedge reg_read) if (monitor_on) rd_seen = rd_seen + 1;

  // Sample slave driving mdio while testbench releases it (mismatch only)
  always @(posedge mdc) if (monitor_on && mismatch_mode) begin
    #5;
    if (reg_read === 1'b1) rd_seen = rd_seen + 1;
    if (reg_write === 1'b1) wr_seen = wr_seen + 1;
    if (!mdio_oe && mdio !== 1'b1) drv_seen = drv_seen + 1;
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

  task idle(input integer n);
    integer j;
    begin
      for (j = 0; j < n; j = j + 1) release_bit;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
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
      idle(40);
    end
  endtask

  // Mismatched frame: no read/write, no mdio drive
  task run_mis(input rd, input [4:0] pa, input [15:0] d);
    begin
      wr_seen = 0; rd_seen = 0; drv_seen = 0;
      mismatch_mode = 1; monitor_on = 1;
      frame(rd, pa, 5'b01101, d);
      monitor_on = 0; mismatch_mode = 0;
      if (rd_seen != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read asserted on mismatch");
      if (wr_seen != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on mismatch");
      if (drv_seen != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] slave drove mdio on mismatch");
      if (reg_read !== 1'b0 || reg_write !== 1'b0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] control not idle after mismatch");
    end
  endtask

  // Positive controls: matching frames must assert controls
  task run_match_write(input [15:0] d, input [4:0] ra);
    begin
      wr_seen = 0; rd_seen = 0; mismatch_mode = 0; monitor_on = 1;
      frame(1'b0, dev_addr, ra, d);
      monitor_on = 0;
      if (wr_seen == 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write did not assert reg_write");
      if (dout_at_write !== d)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write data wrong at reg_write");
      if (addr_at_write !== ra)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching write reg_addr wrong");
    end
  endtask

  task run_match_read(input [4:0] ra);
    begin
      wr_seen = 0; rd_seen = 0; mismatch_mode = 0; monitor_on = 1;
      frame(1'b1, dev_addr, ra, 16'h0);
      monitor_on = 0;
      if (rd_seen == 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] matching read did not assert reg_read");
      if (wr_seen != 0)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on matching read");
    end
  endtask

  integer k;
  reg [4:0] pa_t;
  initial begin
    repeat (6) @(negedge mdc);
    reset = 0;
    idle(40);
    // Positive controls
    run_match_write(16'hA5C3, 5'b00101);
    run_match_read(5'b00110);
    // Single-bit-difference mismatches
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
    // Recovery: matching frames still work after mismatches
    run_match_write(16'h0F1E, 5'b01010);
    run_match_read(5'b01011);
    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end

  initial begin
    #50_000_000;
    $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] timeout");
  end
endmodule

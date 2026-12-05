`timescale 1ns/1ps
module tb_REQ_PHY_ADDRESS_CAPTURE;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg master_oe, master_val;
  wire mdio = master_oe ? master_val : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  reg seen_rd, seen_wr;
  reg [4:0] addr_at_rd, addr_at_wr;
  reg mon_en;

  // Continuous monitor: any output change or either clock edge
  always @(reg_read or reg_write or reg_addr or posedge mdc or negedge mdc) begin
    if (mon_en) begin
      if (reg_read === 1'b1) begin seen_rd = 1; addr_at_rd = reg_addr; end
      if (reg_write === 1'b1) begin seen_wr = 1; addr_at_wr = reg_addr; end
    end
  end

  task bit_out(input b);
    begin
      @(negedge mdc);
      master_oe = 1; master_val = b;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra);
    integer i;
    reg [15:0] d;
    begin
      d = 16'hA55A;
      for (i = 0; i < 32; i = i + 1) bit_out(1);
      bit_out(0); bit_out(1);
      if (rd) begin bit_out(1); bit_out(0); end
      else begin bit_out(0); bit_out(1); end
      for (i = 4; i >= 0; i = i - 1) bit_out(pa[i]);
      for (i = 4; i >= 0; i = i - 1) bit_out(ra[i]);
      if (rd) begin
        // release bus for turnaround and 16 data bits
        @(negedge mdc); master_oe = 0;
        for (i = 0; i < 17; i = i + 1) @(negedge mdc);
      end else begin
        bit_out(1); bit_out(0);
        for (i = 15; i >= 0; i = i - 1) bit_out(d[i]);
      end
      @(negedge mdc); master_oe = 0;
      repeat (3) @(negedge mdc);
    end
  endtask

  task run(input rd, input [4:0] pa, input [4:0] ra, input [4:0] dv, input match);
    begin
      dev_addr = dv;
      seen_rd = 0; seen_wr = 0; addr_at_rd = 0; addr_at_wr = 0;
      frame(rd, pa, ra);
      if (match) begin
        if (rd && !seen_rd) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read match no reg_read pa=%0d", pa);
        if (!rd && !seen_wr) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write match no reg_write pa=%0d", pa);
        if (rd && addr_at_rd !== ra) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read reg_addr wrong");
        if (!rd && addr_at_wr !== ra) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write reg_addr wrong");
      end else begin
        if (seen_rd) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_read on mismatch pa=%0d dev=%0d", pa, dv);
        if (seen_wr) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_write on mismatch pa=%0d dev=%0d", pa, dv);
      end
    end
  endtask

  task do_reset;
    begin
      @(negedge mdc); reset = 1; master_oe = 0;
      repeat (3) @(negedge mdc);
      reset = 0;
      repeat (2) @(negedge mdc);
    end
  endtask

  reg [4:0] addrs [0:7];
  reg [4:0] kk;
  integer k;
  initial begin
    reset = 0; dev_addr = 0; reg_din = 16'h1234; master_oe = 0; master_val = 1;
    seen_rd = 0; seen_wr = 0; mon_en = 0;
    addrs[0]=5'd0; addrs[1]=5'd31; addrs[2]=5'd1; addrs[3]=5'd16;
    addrs[4]=5'd10; addrs[5]=5'd21; addrs[6]=5'd2; addrs[7]=5'd30;
    do_reset;
    mon_en = 1;
    for (k = 0; k < 8; k = k + 1) begin
      kk = k;
      run(0, addrs[k], 5'd7 + kk, addrs[k], 1);
      run(0, addrs[k], 5'd3, addrs[k] ^ 5'd1, 0);
      run(0, addrs[k], 5'd9, addrs[k] ^ 5'd16, 0);
      run(1, addrs[k], 5'd12 + kk, addrs[k], 1);
      run(1, addrs[k], 5'd5, addrs[k] ^ 5'd1, 0);
      run(1, addrs[k], 5'd6, ~addrs[k], 0);
    end
    do_reset;
    run(0, 5'd0, 5'd1, 5'd0, 1);
    run(1, 5'd31, 5'd2, 5'd31, 1);
    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end

  initial begin
    #50000000;
    $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] timeout");
  end
endmodule

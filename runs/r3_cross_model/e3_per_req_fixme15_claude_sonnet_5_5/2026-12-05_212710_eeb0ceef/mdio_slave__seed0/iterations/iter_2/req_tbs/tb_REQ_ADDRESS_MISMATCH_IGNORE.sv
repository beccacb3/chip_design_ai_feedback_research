module tb_REQ_ADDRESS_MISMATCH_IGNORE;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg o, oe;
  tri1 mdio;
  assign mdio = oe ? o : 1'bz;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  reg [15:0] exp_dout;
  reg saw_drive;
  reg mon_en;
  integer wr_cnt, rd_cnt;
  reg [4:0] addr_at_wr, addr_at_rd;

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task fail(input string msg);
    begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s", msg);
    end
  endtask

  // Glitch-sensitive monitors for read/write strobes
  always @(posedge reg_write) if (mon_en) begin
    wr_cnt = wr_cnt + 1; addr_at_wr = reg_addr;
  end
  always @(posedge reg_read) if (mon_en) begin
    rd_cnt = rd_cnt + 1; addr_at_rd = reg_addr;
  end

  // Drive on falling edge, sample after rising edge
  task bit_m(input b, input drive);
    begin
      @(negedge mdc);
      oe = drive; o = b;
      @(posedge mdc);
      #10;
      if (!drive && mdio !== 1'b1) saw_drive = 1;
    end
  endtask

  task frame(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    integer i;
    begin
      for (i = 0; i < 32; i = i + 1) bit_m(1, 1);
      bit_m(0, 1); bit_m(1, 1);
      if (rd) begin bit_m(1, 1); bit_m(0, 1); end
      else begin bit_m(0, 1); bit_m(1, 1); end
      for (i = 4; i >= 0; i = i - 1) bit_m(pa[i], 1);
      for (i = 4; i >= 0; i = i - 1) bit_m(ra[i], 1);
      if (rd) begin
        bit_m(1, 0); bit_m(0, 0);
        for (i = 0; i < 16; i = i + 1) bit_m(1, 0);
      end else begin
        bit_m(1, 1); bit_m(0, 1);
        for (i = 15; i >= 0; i = i - 1) bit_m(d[i], 1);
      end
      for (i = 0; i < 6; i = i + 1) bit_m(1, 0);
    end
  endtask

  task run_mismatch(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      wr_cnt = 0; rd_cnt = 0; saw_drive = 0; mon_en = 1;
      frame(rd, pa, ra, d);
      mon_en = 0;
      if (wr_cnt != 0) fail("reg_write asserted on address mismatch");
      if (rd_cnt != 0) fail("reg_read asserted on address mismatch");
      if (saw_drive) fail("mdio driven by slave on address mismatch");
      if (reg_dout !== exp_dout) fail("reg_dout captured data on mismatch");
      if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after mismatch");
    end
  endtask

  task run_match_write(input [4:0] ra, input [15:0] d);
    begin
      wr_cnt = 0; rd_cnt = 0; mon_en = 1;
      frame(0, dev_addr, ra, d);
      mon_en = 0;
      if (wr_cnt < 1) fail("matching write did not assert reg_write");
      if (rd_cnt != 0) fail("matching write asserted reg_read");
      if (addr_at_wr !== ra) fail("matching write reg_addr wrong");
      if (reg_dout !== d) fail("matching write data not captured");
      exp_dout = d;
    end
  endtask

  task run_match_read(input [4:0] ra);
    begin
      wr_cnt = 0; rd_cnt = 0; saw_drive = 0; mon_en = 1;
      frame(1, dev_addr, ra, 16'h0000);
      mon_en = 0;
      if (rd_cnt < 1) fail("matching read did not assert reg_read");
      if (wr_cnt != 0) fail("matching read asserted reg_write");
      if (addr_at_rd !== ra) fail("matching read reg_addr wrong");
      if (!saw_drive) fail("matching read did not drive mdio");
      if (reg_dout !== exp_dout) fail("matching read changed reg_dout");
    end
  endtask

  integer k;
  reg [4:0] pa;
  initial begin
    mon_en = 0; wr_cnt = 0; rd_cnt = 0; saw_drive = 0;
    addr_at_wr = 0; addr_at_rd = 0;
    reset = 1; oe = 0; o = 1; dev_addr = 5'h05; reg_din = 16'h0000;
    repeat (4) @(posedge mdc);
    #10 reset = 0;
    repeat (2) @(posedge mdc);
    #10;
    if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after reset");

    // Establish known reg_dout via legal matching write
    run_match_write(5'h09, 16'h5A5A);

    // Basic mismatches
    run_mismatch(1, 5'h0A, 5'h03, 16'h0000);
    run_mismatch(0, 5'h0A, 5'h07, 16'hBEEF);

    // Recovery: matching frames after mismatch
    run_match_read(5'h0C);
    run_match_write(5'h0D, 16'h1234);

    // Single-bit differences
    for (k = 0; k < 5; k = k + 1) begin
      pa = 5'h05 ^ (5'h1 << k);
      run_mismatch(1, pa, 5'h11, 16'h0000);
      run_mismatch(0, pa, 5'h12, 16'hA5C3);
    end

    // Sweep all mismatching addresses, incl. same reg addr as a match would use
    for (k = 0; k < 32; k = k + 1) begin
      pa = k[4:0];
      if (pa != dev_addr) begin
        run_mismatch(1, pa, 5'h0D, 16'h0000);
        run_mismatch(0, pa, 5'h0D, ~exp_dout);
      end
    end

    // Interleave: match, mismatch, match
    run_match_write(5'h02, 16'hC0DE);
    run_mismatch(0, 5'h1F, 5'h02, 16'hFFFF);
    run_mismatch(1, 5'h00, 5'h02, 16'h0000);
    run_match_read(5'h02);
    run_match_write(5'h03, 16'h0F0F);

    // Change dev_addr: former match now mismatches
    dev_addr = 5'h1A;
    run_mismatch(0, 5'h05, 5'h04, 16'h7777);
    run_mismatch(1, 5'h05, 5'h04, 16'h0000);
    run_match_write(5'h04, 16'h7777);
    run_mismatch(0, 5'h1B, 5'h04, 16'h1111);

    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end
endmodule

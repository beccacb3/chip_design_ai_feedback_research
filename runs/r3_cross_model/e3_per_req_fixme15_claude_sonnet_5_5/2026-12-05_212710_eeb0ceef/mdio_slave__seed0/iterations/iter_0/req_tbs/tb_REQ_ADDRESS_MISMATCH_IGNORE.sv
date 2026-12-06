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

  integer errs;
  reg [15:0] dout_before;
  reg saw_rw;
  reg saw_drive;

  initial mdc = 0;
  always #50 mdc = ~mdc;

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %0s", msg);
    end
  endtask

  // drive one bit on falling edge, check on following rising edge
  task bit_m(input b, input drive);
    begin
      @(negedge mdc);
      oe = drive; o = b;
      @(posedge mdc);
      #10;
      if (reg_read !== 1'b0 && reg_read !== 1'bx) saw_rw = 1;
      if (reg_write !== 1'b0 && reg_write !== 1'bx) saw_rw = 1;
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
        for (i = 0; i < 16; i = i + 1) begin
          bit_m(1, 0);
          if (mdio !== 1'b1) saw_drive = 1;
        end
      end else begin
        bit_m(1, 1); bit_m(0, 1);
        for (i = 15; i >= 0; i = i - 1) bit_m(d[i], 1);
      end
      for (i = 0; i < 6; i = i + 1) bit_m(1, 0);
    end
  endtask

  task run_mismatch(input rd, input [4:0] pa, input [4:0] ra, input [15:0] d);
    begin
      saw_rw = 0; saw_drive = 0;
      dout_before = reg_dout;
      frame(rd, pa, ra, d);
      if (saw_rw) fail("read/write asserted on mismatch");
      if (saw_drive) fail("mdio driven on mismatch read");
      if (reg_dout !== dout_before) fail("reg_dout changed on mismatch");
      if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after mismatch");
    end
  endtask

  integer k;
  initial begin
    reset = 1; oe = 0; o = 1; dev_addr = 5'h05; reg_din = 16'h0000;
    repeat (4) @(posedge mdc);
    #10 reset = 0;
    repeat (2) @(posedge mdc);
    #10;
    if (reg_read !== 1'b0 || reg_write !== 1'b0) fail("not idle after reset");

    // mismatched read
    run_mismatch(1, 5'h0A, 5'h03, 16'h0000);
    // mismatched write
    run_mismatch(0, 5'h0A, 5'h07, 16'hBEEF);
    // single-bit differences
    for (k = 0; k < 5; k = k + 1) begin
      run_mismatch(1, 5'h05 ^ (5'h1 << k), 5'h11, 16'h0000);
      run_mismatch(0, 5'h05 ^ (5'h1 << k), 5'h12, 16'hA5C3);
    end

    // positive control: matching write must assert reg_write
    saw_rw = 0;
    frame(0, 5'h05, 5'h09, 16'h1234);
    if (!saw_rw && reg_dout !== 16'h1234)
      fail("matching frame produced no activity (stimulus ineffective)");

    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end
endmodule

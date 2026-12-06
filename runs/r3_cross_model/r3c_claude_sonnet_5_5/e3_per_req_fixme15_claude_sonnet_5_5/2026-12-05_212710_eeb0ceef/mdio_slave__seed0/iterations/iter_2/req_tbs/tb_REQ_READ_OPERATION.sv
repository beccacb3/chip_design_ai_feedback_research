module tb_REQ_READ_OPERATION;
  reg reset, mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  reg mdio_drv, mdio_en;
  tri1 mdio;
  wire [4:0] reg_addr;
  wire reg_read, reg_write;
  wire [15:0] reg_dout;
  assign mdio = mdio_en ? mdio_drv : 1'bz;

  mdio_slave dut(.reset(reset), .mdc(mdc), .mdio(mdio), .dev_addr(dev_addr),
    .reg_addr(reg_addr), .reg_read(reg_read), .reg_write(reg_write),
    .reg_dout(reg_dout), .reg_din(reg_din));

  initial mdc = 0;
  always #50 mdc = ~mdc;

  // Continuous reg_read monitor (catches short pulses at any time)
  reg capture, rd_seen;
  initial begin capture = 0; rd_seen = 0; end
  always @(reg_read) if (capture && reg_read === 1'b1) rd_seen = 1;
  always @(posedge mdc or negedge mdc) if (capture && reg_read === 1'b1) rd_seen = 1;

  task mbit(input b);
    begin
      @(negedge mdc);
      mdio_en = 1; mdio_drv = b;
    end
  endtask

  // op: 2'b10 read, others non-read; exp_drive: slave should respond with data
  // inv_ta: master drives 1 on the 2nd turnaround bit (checked only for no-crash/recovery)
  task frame(input [4:0] pa, input [4:0] ra, input [1:0] op, input [15:0] data,
             input exp_drive);
    integer i;
    begin
      reg_din = data;
      for (i = 0; i < 32; i = i + 1) mbit(1);
      mbit(0); mbit(1);
      capture = 1; rd_seen = 0;
      mbit(op[1]); mbit(op[0]);
      for (i = 4; i >= 0; i = i - 1) mbit(pa[i]);
      for (i = 4; i >= 0; i = i - 1) mbit(ra[i]);
      // turnaround bit 1: master releases
      @(negedge mdc); mdio_en = 0;
      // turnaround bit 2: slave drives 0 on a read
      @(negedge mdc);
      if (exp_drive) begin
        if (mdio !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] turnaround bit not driven low");
      end else begin
        if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] slave drove line when it should not");
      end
      for (i = 15; i >= 0; i = i - 1) begin
        @(negedge mdc);
        if (exp_drive) begin
          if (mdio !== data[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] data bit %0d mismatch", i);
        end else begin
          if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver active when idle/mismatch");
        end
      end
      repeat (3) @(negedge mdc);
      capture = 0;
      if (exp_drive && !rd_seen) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read never asserted");
      if (!exp_drive && rd_seen) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted unexpectedly");
      if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver not released after completion");
      mdio_en = 1; mdio_drv = 1;
      repeat (2) @(negedge mdc);
      if (reg_read !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read stuck after completion");
    end
  endtask

  integer k;
  reg [15:0] vals [0:5];
  initial begin
    vals[0] = 16'h0000; vals[1] = 16'hFFFF; vals[2] = 16'hA5C3;
    vals[3] = 16'h1234; vals[4] = 16'h8001; vals[5] = 16'h5A5A;
    mdio_en = 0; mdio_drv = 1; reset = 1; dev_addr = 5'h09; reg_din = 0;
    repeat (4) @(negedge mdc);
    reset = 0;
    mdio_en = 1; mdio_drv = 1;
    repeat (2) @(negedge mdc);
    if (mdio !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] driver enabled while idle");
    // reads of various data (zeros, ones, mixed)
    for (k = 0; k < 6; k = k + 1)
      frame(5'h09, 5'h05 + k, 2'b10, vals[k], 1);
    // opcode second bit differs (11): no read
    frame(5'h09, 5'h03, 2'b11, 16'hFFFF, 0);
    // write opcode (01): no read drive
    frame(5'h09, 5'h03, 2'b01, 16'hFFFF, 0);
    // address mismatch
    frame(5'h0A, 5'h03, 2'b10, 16'hFFFF, 0);
    // read still works after the above
    frame(5'h09, 5'h1F, 2'b10, 16'hC3A5, 1);
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end

  initial begin
    #3000000;
    $fatal(1, "FAIL: [REQ_READ_OPERATION] timeout");
  end
endmodule

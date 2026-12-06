module tb_REQ_WRITE_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  reg [3:0] exp_ptr;
  integer lvl;   // independent model of FIFO occupancy (0..8)

  task automatic fail(input [255:0] msg);
    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %0s", msg);
  endtask

  // one write-clock cycle: drive at negedge, check, then check after posedge
  task automatic cyc(input w);
    reg exp_we;
    begin
      @(negedge wclk);
      wen = w;
      #1;
      if (wfull !== (lvl >= 8)) fail("wfull does not match model");
      exp_we = w && (lvl < 8);
      if (mem_wen !== exp_we) fail("mem_wen mismatch");
      if (mem_waddr !== exp_ptr) fail("mem_waddr != write pointer");
      @(posedge wclk);
      #1;
      if (exp_we) begin
        exp_ptr = exp_ptr + 4'd1;
        lvl = lvl + 1;
      end
      if (mem_waddr !== exp_ptr) fail("write pointer wrong after edge");
    end
  endtask

  // drain: read until rempty, then let the read pointer sync to write side
  task automatic drain;
    integer t;
    begin
      @(negedge wclk); wen = 0;
      t = 0;
      @(negedge rclk);
      while (rempty !== 1'b1 && t < 100) begin
        ren = 1;
        @(negedge rclk);
        t = t + 1;
      end
      ren = 0;
      if (t >= 100) fail("drain timeout");
      repeat (8) @(posedge wclk);
      #1;
      lvl = 0;
      if (wfull !== 1'b0) fail("wfull not cleared after drain");
      if (mem_waddr !== exp_ptr) fail("pointer changed while write disabled");
    end
  endtask

  integer i, r;
  initial begin
    exp_ptr = 0; lvl = 0;
    repeat (3) @(posedge wclk);
    #1;
    if (mem_waddr !== 4'd0) fail("pointer not zero in reset");
    if (mem_wen !== 1'b0) fail("mem_wen in reset");
    @(negedge wclk); wrst_n = 1; rrst_n = 1;
    repeat (3) @(posedge wclk);
    #1;
    if (wfull !== 1'b0) fail("wfull after reset");

    // write_disabled
    for (i=0;i<3;i=i+1) cyc(0);
    // accepted_write
    for (i=0;i<3;i=i+1) cyc(1);
    cyc(0);
    for (i=0;i<5;i=i+1) cyc(1);
    // now full: blocked_full_write
    for (i=0;i<3;i=i+1) cyc(1);
    cyc(0);
    if (exp_ptr !== 4'd8) fail("model ptr mismatch");

    // write_pointer_wrap: refill repeatedly, crossing 16
    for (r=0;r<3;r=r+1) begin
      drain;
      for (i=0;i<8;i=i+1) cyc(1);
      for (i=0;i<2;i=i+1) cyc(1); // blocked
      cyc(0);
    end

    // write_reset mid-operation (async, both domains to keep state consistent)
    #3 wrst_n = 0; rrst_n = 0;
    #1;
    if (mem_waddr !== 4'd0) fail("pointer not cleared by reset");
    if (mem_wen !== 1'b0) fail("mem_wen during reset");
    @(posedge wclk); @(posedge wclk);
    @(negedge wclk); wrst_n = 1; rrst_n = 1;
    exp_ptr = 0; lvl = 0;
    repeat (3) @(posedge wclk);
    cyc(0);
    cyc(1);
    cyc(1);
    if (exp_ptr !== 4'd2) fail("post-reset writes");

    $display("PASS: [REQ_WRITE_CONTROL]");
    $finish;
  end
endmodule

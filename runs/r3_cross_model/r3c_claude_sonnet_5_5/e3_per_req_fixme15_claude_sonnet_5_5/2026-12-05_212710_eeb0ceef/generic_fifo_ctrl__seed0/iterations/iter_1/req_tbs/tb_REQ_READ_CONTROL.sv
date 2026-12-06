module tb_REQ_READ_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer i, n, adv_cnt, empty_rej, dis_rej, wraps;
  reg [3:0] p_addr;
  reg       p_empty;
  reg [3:0] e_addr;

  // One read cycle: drive at negedge, sample pre-edge state, check after posedge
  task rcycle(input r);
    begin
      @(negedge rclk);
      ren = r;
      #1;
      p_addr  = mem_raddr;
      p_empty = rempty;
      if (^p_addr === 1'bx) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr is X");
      if (p_empty === 1'bx) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty is X");
      if (mem_ren !== r) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren");
      @(posedge rclk);
      #1;
      e_addr = p_addr;
      if (r && !p_empty) begin
        e_addr = p_addr + 4'd1;
        adv_cnt = adv_cnt + 1;
        if (p_addr == 4'd15) wraps = wraps + 1;
      end
      else if (r && p_empty) empty_rej = empty_rej + 1;
      else dis_rej = dis_rej + 1;
      if (mem_raddr !== e_addr)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d != expected %0d (ren=%0b empty=%0b prev=%0d)",
               mem_raddr, e_addr, r, p_empty, p_addr);
    end
  endtask

  task write_n(input integer cnt);
    integer k;
    begin
      for (k = 0; k < cnt; k = k + 1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  // Idle reads until rempty deasserts (with timeout)
  task wait_nonempty;
    integer t;
    begin
      t = 0;
      while (rempty !== 1'b0 && t < 40) begin
        rcycle(0);
        t = t + 1;
      end
      if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty never deasserted after write");
    end
  endtask

  // Read until empty, then extra read attempts while empty
  task drain;
    integer t;
    begin
      t = 0;
      while (rempty === 1'b0 && t < 40) begin
        rcycle(1);
        t = t + 1;
      end
      if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] FIFO failed to drain");
      repeat (3) rcycle(1);
    end
  endtask

  initial begin
    adv_cnt = 0; empty_rej = 0; dis_rej = 0; wraps = 0;
    #23 wrst_n = 1;
    // read reset: pointer zero while in reset, even with ren high
    ren = 1;
    #30;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero in reset");
    repeat (3) @(posedge rclk);
    #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved during reset");
    @(negedge rclk); ren = 0; rrst_n = 1;

    // empty read requests
    repeat (2) rcycle(0);
    for (i = 0; i < 4; i = i + 1) begin
      rcycle(1);
      if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty");
    end

    // write, then read disabled with non-empty
    write_n(5);
    wait_nonempty;
    for (i = 0; i < 4; i = i + 1) begin
      rcycle(0);
      if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced with ren low");
    end

    // accepted reads
    for (i = 1; i <= 5; i = i + 1) begin
      rcycle(1);
      if (mem_raddr !== i[3:0]) $fatal(1, "FAIL: [REQ_READ_CONTROL] accepted read did not increment");
    end
    // drain any remainder and attempt reads while empty
    drain;
    if (mem_raddr !== 4'd5) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer wrong after drain (%0d)", mem_raddr);

    // wrap: repeated bursts, interleaved disabled cycles
    for (n = 0; n < 7; n = n + 1) begin
      write_n(5);
      wait_nonempty;
      rcycle(0);
      drain;
      rcycle(0);
    end
    if (wraps < 1) $fatal(1, "FAIL: [REQ_READ_CONTROL] read pointer wrap not exercised");

    // mid-run async reset after pointer advanced
    write_n(3);
    wait_nonempty;
    rcycle(1); rcycle(1);
    if (mem_raddr === 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer did not advance before reset");
    #3 rrst_n = 0; #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] async reset did not clear pointer");
    repeat (3) @(posedge rclk);
    #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer nonzero in second reset");
    @(negedge rclk); ren = 0; rrst_n = 1;
    rcycle(0);
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer nonzero after reset release");
    // continue reading after reset using per-cycle checks
    repeat (10) rcycle(1);

    if (adv_cnt == 0 || empty_rej == 0 || dis_rej == 0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] scenario coverage incomplete");
    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1, "FAIL: [REQ_READ_CONTROL] timeout");
  end
endmodule

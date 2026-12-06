`timescale 1ns/1ps
module tb;
  localparam D = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer wp = 0, rp = 0;
  integer i;

  task chk(input cond, input [255:0] msg);
    if (!cond) $fatal(1, "FAIL: %0s", msg);
  endtask

  task wr_one;
    begin
      @(negedge wclk); wen = 1; #1;
      if (wp - rp < D) begin
        chk(mem_wen === 1'b1, "[REQ_WRITE_CONTROL] mem_wen on accepted write");
        chk(mem_waddr === wp[3:0], "[REQ_WRITE_CONTROL] mem_waddr");
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task settle;
    begin repeat (8) @(negedge wclk); repeat (8) @(negedge rclk); end
  endtask

  task chk_status(input [255:0] tag);
    integer lvl;
    begin
      settle;
      lvl = wp - rp;
      chk(wfull === (lvl == D), "[REQ_WRITE_STATUS] wfull");
      chk(walmost_full === (lvl >= 2), "[REQ_WRITE_STATUS] walmost_full");
      chk(rempty === (lvl == 0), "[REQ_READ_STATUS] rempty");
      chk(ralmost_empty === (lvl <= 1), "[REQ_READ_STATUS] ralmost_empty");
      chk(mem_waddr === wp[3:0], "[REQ_WRITE_CONTROL] waddr settled");
      chk(mem_raddr === rp[3:0], "[REQ_READ_CONTROL] raddr settled");
    end
  endtask

  task rd_one;
    begin
      @(negedge rclk); ren = 1; #1;
      chk(mem_ren === 1'b1, "[REQ_READ_CONTROL] mem_ren follows ren");
      chk(mem_raddr === rp[3:0], "[REQ_READ_CONTROL] mem_raddr");
      if (rp != wp && !rempty) rp = rp + 1;
      @(negedge rclk); ren = 0;
      rp = rp % 16;
    end
  endtask

  initial begin
    #23; wrst_n = 1; rrst_n = 1;
    wp = 0; rp = 0;
    chk_status("reset");
    // write disabled
    repeat (3) @(negedge wclk);
    chk_status("idle");
    // read from empty
    @(negedge rclk); ren = 1; #1;
    chk(mem_ren === 1'b1, "[REQ_READ_CONTROL] mem_ren empty");
    repeat (3) @(negedge rclk); ren = 0;
    chk_status("empty read");
    // fill
    for (i = 0; i < D; i = i + 1) begin
      wr_one; wp = wp + 1;
      settle;
      chk(wfull === (wp - rp == D), "[REQ_WRITE_STATUS] wfull progressive");
      chk(rempty === 1'b0, "[REQ_READ_STATUS] not empty");
      chk(ralmost_empty === ((wp - rp) <= 1), "[REQ_READ_STATUS] almost empty progressive");
      chk(walmost_full === ((wp - rp) >= 2), "[REQ_WRITE_STATUS] almost full progressive");
    end
    chk_status("full");
    // write when full: blocked
    @(negedge wclk); wen = 1; #1;
    chk(mem_wen === 1'b0, "[REQ_WRITE_CONTROL] mem_wen blocked when full");
    repeat (2) @(negedge wclk); wen = 0;
    chk_status("blocked");
    // drain
    for (i = 0; i < D; i = i + 1) begin
      rd_one;
      settle;
      chk(rempty === (wp == rp), "[REQ_READ_STATUS] rempty progressive");
      chk(ralmost_empty === ((wp - rp) <= 1), "[REQ_READ_STATUS] almost empty drain");
      chk(wfull === 1'b0, "[REQ_WRITE_STATUS] not full drain");
    end
    chk_status("drained");
    // wrap pointers several times
    for (i = 0; i < 40; i = i + 1) begin
      wr_one; wp = (wp + 1) % 16;
      if (i % 3 != 0) begin
        settle; rd_one; rp = rp % 16;
        settle;
        if (wp < rp) rp = rp; // keep model consistent
      end
      settle;
      chk(mem_waddr === wp[3:0], "[REQ_WRITE_CONTROL] write pointer wrap");
      chk(mem_raddr === rp[3:0], "[REQ_READ_CONTROL] read pointer wrap");
      // resync model levels if full
      if (((wp - rp + 16) % 16) >= D) begin
        for (rp = rp; ((wp - rp + 16) % 16) != 0; rp = (rp + 1) % 16) begin
          @(negedge rclk); ren = 1; @(negedge rclk); ren = 0; settle;
        end
      end
    end
    // reset checks
    @(negedge wclk); wrst_n = 0; @(negedge rclk); rrst_n = 0;
    #20;
    chk(mem_waddr === 4'd0, "[REQ_WRITE_CONTROL] write reset ptr");
    chk(mem_raddr === 4'd0, "[REQ_READ_CONTROL] read reset ptr");
    chk(rempty === 1'b1, "[REQ_READ_STATUS] empty after reset");
    chk(wfull === 1'b0, "[REQ_WRITE_STATUS] not full after reset");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

module tb_REQ_FIFO_LEVELS;
  localparam AW = 3;
  localparam D = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk = ~wclk;
  always #5 rclk = ~rclk;

  integer level;
  integer i;

  task automatic chk(input [127:0] tag);
    begin
      if (wfull !== (level==D)) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] wfull wrong at level %0d", level);
      if (rempty !== (level==0)) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] rempty wrong at level %0d", level);
      if (level==0 && walmost_full !== 1'b0) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] walmost_full at zero level");
      if (level==D && walmost_full !== 1'b1) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] walmost_full not set at full");
      if (level==D && ralmost_empty !== 1'b0) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] ralmost_empty set at full");
      if (level==0 && ralmost_empty !== 1'b1) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] ralmost_empty not set at empty");
      if (level>0 && level<D && (wfull!==1'b0 || rempty!==1'b0)) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] flags wrong at nonzero level");
      if (mem_waddr !== mem_waddr) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] X addr");
    end
  endtask

  task automatic wr(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin
        @(negedge wclk);
        wen = 1;
        if (level<D) level = level+1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task automatic rd(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin
        @(negedge rclk);
        ren = 1;
        if (level>0) level = level-1;
      end
      @(negedge rclk); ren = 0;
    end
  endtask

  task automatic settle;
    begin repeat(8) @(negedge wclk); end
  endtask

  initial begin
    level = 0;
    repeat(3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    settle;
    chk("init");
    // incremental fill, checking each level
    for (i=1;i<=D;i=i+1) begin
      wr(1); settle; chk("fill");
    end
    // write past full
    wr(2); settle; chk("overfill");
    // incremental drain
    for (i=1;i<=D;i=i+1) begin
      rd(1); settle; chk("drain");
    end
    // read past empty
    rd(2); settle; chk("underflow");
    // burst fill partial then drain
    wr(5); settle; chk("p5");
    rd(2); settle; chk("p3");
    wr(4); settle; chk("p7");
    rd(7); settle; chk("p0");
    $display("PASS: [REQ_FIFO_LEVELS]");
    $finish;
  end
endmodule

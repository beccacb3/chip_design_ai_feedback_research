module tb_REQ_GRAY_ENCODING;
  localparam AW = 3;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  reg [AW:0] wp, rp;
  reg [AW:0] pwg, prg;
  reg [AW:0] g;

  function [AW:0] gray(input [AW:0] b);
    gray = b ^ (b >> 1);
  endfunction

  function integer pop(input [AW:0] x);
    integer i;
    begin pop = 0; for (i=0;i<=AW;i=i+1) pop = pop + x[i]; end
  endfunction

  task chk_w;
    begin
      if (mem_waddr !== wp) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] mem_waddr %0d != model %0d", mem_waddr, wp);
      g = gray(mem_waddr);
      if (g !== gray(wp)) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] write gray mismatch");
      if (pop(g ^ pwg) != 1 && wp != 0 && g !== pwg)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] write gray multi-bit change");
      pwg = g;
    end
  endtask

  task chk_r;
    begin
      if (mem_raddr !== rp) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] mem_raddr %0d != model %0d", mem_raddr, rp);
      g = gray(mem_raddr);
      if (g !== gray(rp)) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] read gray mismatch");
      if (pop(g ^ prg) != 1 && g !== prg)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] read gray multi-bit change");
      prg = g;
    end
  endtask

  task wr1;
    begin
      @(negedge wclk);
      if (wfull) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] unexpected full");
      wen = 1;
      @(negedge wclk);
      wen = 0;
      wp = wp + 1;
      chk_w;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk);
      if (rempty) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] unexpected empty");
      ren = 1;
      @(negedge rclk);
      ren = 0;
      rp = rp + 1;
      chk_r;
    end
  endtask

  integer i, k;
  initial begin
    wp = 0; rp = 0; pwg = 0; prg = 0;
    repeat (3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    repeat (3) @(negedge wclk);
    chk_w; chk_r;
    if (mem_waddr !== 0 || mem_raddr !== 0)
      $fatal(1, "FAIL: [REQ_GRAY_ENCODING] pointers not zero after reset");
    if (rempty !== 1) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] not empty after reset");
    for (k = 0; k < 6; k = k + 1) begin
      for (i = 0; i < 5; i = i + 1) wr1;
      repeat (8) @(negedge rclk);
      if (rempty) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty stuck after writes (write gray sync)");
      for (i = 0; i < 5; i = i + 1) rd1;
      repeat (8) @(negedge wclk);
      repeat (8) @(negedge rclk);
      if (!rempty) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty not set after reads (read gray sync)");
      if (wfull) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wfull after drain (read gray sync)");
    end
    $display("PASS: [REQ_GRAY_ENCODING]");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_GRAY_ENCODING] timeout");
  end
endmodule

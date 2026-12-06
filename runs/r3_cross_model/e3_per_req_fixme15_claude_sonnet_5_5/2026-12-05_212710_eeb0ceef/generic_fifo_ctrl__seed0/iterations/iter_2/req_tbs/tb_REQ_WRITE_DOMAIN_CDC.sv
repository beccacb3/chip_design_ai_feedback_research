module tb_REQ_WRITE_DOMAIN_CDC;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;
  integer i;
  reg ok;

  task wcyc(input integer n);
    integer k;
    begin for(k=0;k<n;k=k+1) @(negedge wclk); end
  endtask
  task rcyc(input integer n);
    integer k;
    begin for(k=0;k<n;k=k+1) @(negedge rclk); end
  endtask

  initial begin
    #3;
    wcyc(2);
    // reset checks with rrst held
    if (wfull!==1'b0 || walmost_full!==1'b0 || mem_waddr!==4'd0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] bad write reset state");
    wrst_n=1;
    // fill with read domain in reset
    wen=1;
    for(i=0;i<20 && !wfull;i=i+1) wcyc(1);
    wen=0; wcyc(2);
    if (wfull!==1'b1)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] not full after fill");
    if (mem_waddr!==4'd8)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] waddr not 8 at full");
    // write domain reset while full
    #1 wrst_n=0; #1;
    if (wfull!==1'b0 || walmost_full!==1'b0 || mem_waddr!==4'd0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] write reset did not clear");
    wcyc(3);
    if (wfull!==1'b0 || mem_waddr!==4'd0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] state not held in reset");
    wrst_n=1; wcyc(2);
    if (wfull!==1'b0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wfull after reset release");
    // refill
    wen=1;
    for(i=0;i<20 && !wfull;i=i+1) wcyc(1);
    wen=0; wcyc(3);
    if (wfull!==1'b1)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] not full after refill");
    // read pointer crossing
    rrst_n=1; rcyc(6);
    if (rempty!==1'b0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rempty with full fifo");
    ren=1; rcyc(1); ren=0;
    ok=0;
    for(i=0;i<6;i=i+1) begin
      wcyc(1);
      if (!wfull) ok=1;
    end
    if (!ok)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer never crossed");
    // settled
    wcyc(4);
    if (wfull!==1'b0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wfull not settled low");
    wen=1; wcyc(1); wen=0; wcyc(3);
    if (wfull!==1'b1)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] not full after refill one");
    $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
    $finish;
  end
endmodule

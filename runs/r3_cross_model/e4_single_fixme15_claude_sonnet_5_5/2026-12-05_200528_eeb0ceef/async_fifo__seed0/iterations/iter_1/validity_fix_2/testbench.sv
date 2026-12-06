`timescale 1ns/1ps
module tb;
  localparam W = 8;
  localparam DP = 4;
  reg wr_clk = 0, rd_clk = 0, wr_reset_n = 0, rd_reset_n = 0;
  reg wr_en = 0, rd_en = 0;
  reg [W-1:0] wr_data = 0;
  wire [W-1:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty),
    .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [W-1:0] q [0:255];
  integer head = 0, tail = 0;
  integer i, n;
  reg [W-1:0] got;
  reg prev_afull, prev_aempty;

  // Spec-grounded checks only
  task check_flags;
    begin
      if ((^{full, empty, afull, aempty}) === 1'bx)
        $fatal(1, "FAIL: [REQ_RESET] flags unknown");
      if (full === 1'b1 && empty === 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] full and empty both set");
      if (full === 1'b1 && afull !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] full but not afull");
      if (empty === 1'b1 && aempty !== 1'b1)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty but not aempty");
    end
  endtask

  task wr_one(input [W-1:0] d);
    begin
      @(negedge wr_clk);
      wr_data = d; wr_en = 1;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task push(input [W-1:0] d);
    begin
      q[tail] = d; tail = tail + 1;
      wr_one(d);
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_READ] unexpected empty");
      #1;
      got = rd_data;
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      #1;
      if (got !== q[head]) begin
        if (rd_data !== q[head])
          $fatal(1, "FAIL: [REQ_READ] data mismatch got %h exp %h", got, q[head]);
      end
      head = head + 1;
    end
  endtask

  task settle;
    begin
      repeat (10) @(negedge wr_clk);
      repeat (10) @(negedge rd_clk);
      check_flags;
    end
  endtask

  initial begin
    #53;
    wr_reset_n = 0; rd_reset_n = 0;
    repeat (6) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not set after reset");
    if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full set after reset");
    if (aempty !== 1) $fatal(1, "FAIL: [REQ_RESET] aempty not set after reset");
    if (afull !== 0) $fatal(1, "FAIL: [REQ_RESET] afull set after reset");

    // disabled write keeps empty
    @(negedge wr_clk); wr_data = 8'h55; wr_en = 0;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_WRITE] disabled write changed state");

    // write zero
    push(8'h00);
    settle;
    if (empty !== 0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted");
    rd_one;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted");

    // fill sweep: afull non-decreasing, aempty non-increasing
    prev_afull = afull; prev_aempty = aempty;
    for (i = 0; i < DP; i = i + 1) begin
      push(8'hA0 + i);
      settle;
      if (empty !== 0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty with data");
      if (prev_afull === 1'b1 && afull !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull dropped while filling");
      if (prev_aempty === 1'b0 && aempty !== 1'b0)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty rose while filling");
      prev_afull = afull; prev_aempty = aempty;
    end
    if (full !== 1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not asserted");
    if (afull !== 1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not asserted when full");
    if (empty !== 0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty while full");

    // write when full ignored
    wr_one(8'hEE);
    settle;
    if (full !== 1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full lost after overflow write");

    // drain sweep: afull non-increasing, aempty non-decreasing
    rd_one;
    settle;
    if (full !== 0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not deasserted");
    prev_afull = afull; prev_aempty = aempty;
    for (i = 1; i < DP; i = i + 1) begin
      rd_one;
      settle;
      if (prev_afull === 1'b0 && afull !== 1'b0)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull rose while draining");
      if (prev_aempty === 1'b1 && aempty !== 1'b1)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty fell while draining");
      prev_afull = afull; prev_aempty = aempty;
    end
    if (empty !== 1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] not empty after drain");
    if (aempty !== 1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not set after drain");
    if (afull !== 0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull stuck after drain");
    if (full !== 0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] stale full flag");

    // disabled read keeps data
    push(8'h3C);
    settle;
    @(negedge rd_clk); rd_en = 0;
    settle;
    if (empty !== 0) $fatal(1, "FAIL: [REQ_READ] disabled read consumed data");
    rd_one;
    settle;

    // wraparound, single entries
    for (i = 0; i < 20; i = i + 1) begin
      push(8'h10 + i);
      settle;
      rd_one;
    end
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] not empty after wrap");

    // wrap with partial fills
    for (n = 1; n <= DP; n = n + 1) begin
      for (i = 0; i < n; i = i + 1) push(8'hC0 + i + n);
      settle;
      if (n == DP && full !== 1)
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] full after wrap");
      if (n < DP && full !== 0)
        $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] spurious full after wrap");
      for (i = 0; i < n; i = i + 1) rd_one;
      settle;
      if (empty !== 1) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] count wrong");
    end

    // concurrent write and read
    for (i = 0; i < 2; i = i + 1) push(8'h60 + i);
    settle;
    fork
      begin : wthr
        integer k;
        for (k = 0; k < 8; k = k + 1) begin
          @(negedge wr_clk);
          if (full !== 1'b1) begin
            wr_data = 8'h70 + k; wr_en = 1;
            q[tail] = 8'h70 + k; tail = tail + 1;
          end else begin
            wr_en = 0; k = k - 1;
          end
          @(negedge wr_clk); wr_en = 0;
          repeat (3) @(negedge wr_clk);
        end
      end
      begin : rthr
        integer m;
        for (m = 0; m < 10; m = m + 1) begin
          @(negedge rd_clk);
          while (empty !== 1'b0) @(negedge rd_clk);
          #1; got = rd_data; rd_en = 1;
          @(negedge rd_clk); rd_en = 0; #1;
          if (got !== q[head] && rd_data !== q[head])
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch got %h exp %h", got, q[head]);
          head = head + 1;
          repeat (2) @(negedge rd_clk);
        end
      end
    join
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] final not empty");

    // resets with data present
    push(8'h77);
    settle;
    @(negedge wr_clk); wr_reset_n = 0;
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1;
    @(negedge rd_clk); rd_reset_n = 0;
    repeat (4) @(negedge rd_clk);
    rd_reset_n = 1;
    head = tail;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not set after both resets");
    if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full set after both resets");

    push(8'h99);
    settle;
    if (empty !== 0) $fatal(1, "FAIL: [REQ_RESET] not usable after reset");
    rd_one;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] not empty at end");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #3000000;
    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] timeout");
  end
endmodule

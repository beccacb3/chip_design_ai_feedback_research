module tb_REQ_WRITE;
  localparam W = 8;
  localparam DP = 4;
  reg wr_clk = 0, rd_clk = 0, wr_reset_n = 0, rd_reset_n = 0, wr_en = 0, rd_en = 0;
  reg [W-1:0] wr_data = 0;
  wire [W-1:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut (.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
                  .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n),
                  .rd_en(rd_en), .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  task automatic wr(input [W-1:0] d, input en);
    begin
      @(negedge wr_clk);
      wr_en = en; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0; wr_data = 8'hEE;
    end
  endtask

  task automatic wait_nonempty;
    integer i;
    begin
      i = 0;
      while (empty && i < 50) begin @(negedge rd_clk); i = i + 1; end
      if (empty) $fatal(1, "FAIL: [REQ_WRITE] FIFO stayed empty after write");
    end
  endtask

  task automatic rd(input [W-1:0] exp);
    begin
      wait_nonempty;
      @(negedge rd_clk);
      #1;
      if (rd_data !== exp)
        $fatal(1, "FAIL: [REQ_WRITE] read data %h expected %h", rd_data, exp);
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  task automatic expect_empty;
    begin
      repeat (8) @(negedge rd_clk);
      if (!empty) $fatal(1, "FAIL: [REQ_WRITE] FIFO not empty");
    end
  endtask

  integer k;
  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (4) @(negedge wr_clk);
    expect_empty;

    // write_disabled on empty FIFO
    wr(8'hA5, 0);
    wr(8'h5A, 0);
    expect_empty;

    // write_nonzero
    wr(8'h3C, 1);
    rd(8'h3C);
    expect_empty;

    // write_zero
    wr(8'h00, 1);
    rd(8'h00);
    expect_empty;

    // disabled write between enabled writes must not advance the pointer
    wr(8'h11, 1);
    wr(8'h99, 0);
    wr(8'h22, 1);
    rd(8'h11);
    rd(8'h22);
    expect_empty;

    // write_last_address: fill to DP entries, check full
    for (k = 0; k < DP; k = k + 1) wr(8'h40 + k, 1);
    repeat (8) @(negedge wr_clk);
    if (!full) $fatal(1, "FAIL: [REQ_WRITE] full not set after DP writes");
    for (k = 0; k < DP; k = k + 1) rd(8'h40 + k);
    expect_empty;
    repeat (8) @(negedge wr_clk);
    if (full) $fatal(1, "FAIL: [REQ_WRITE] full still set after drain");

    // post-wrap writes
    for (k = 0; k < DP; k = k + 1) wr(8'h80 + k, 1);
    for (k = 0; k < DP; k = k + 1) rd(8'h80 + k);
    expect_empty;

    $display("PASS: [REQ_WRITE]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1, "FAIL: [REQ_WRITE] timeout");
  end
endmodule

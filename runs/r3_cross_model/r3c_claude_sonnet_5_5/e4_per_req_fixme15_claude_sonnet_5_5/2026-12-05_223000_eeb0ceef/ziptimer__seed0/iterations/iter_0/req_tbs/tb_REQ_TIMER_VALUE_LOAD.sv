module tb_REQ_TIMER_VALUE_LOAD;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 1, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer dut(.i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data), .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  task automatic wr(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(posedge i_clk); #1;
      if (o_wb_ack !== 1'b1)
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] no ack on write");
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
      @(posedge i_clk); #1;
      if (o_wb_data[BW-2:0] !== d[BW-2:0])
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] value mismatch got %h exp %h",
               o_wb_data[BW-2:0], d[BW-2:0]);
      if (o_wb_data[BW-1] !== d[BW-1])
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] reload flag mismatch");
    end
  endtask

  integer i;
  reg [BW-1:0] vals [0:7];

  initial begin
    vals[0] = 32'h00000064; vals[1] = 32'h80000064;
    vals[2] = 32'h7FFFFFFF; vals[3] = 32'hFFFFFFFF;
    vals[4] = 32'h00000001; vals[5] = 32'h80000001;
    vals[6] = 32'h12345678; vals[7] = 32'h92345678;
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    // load_timer_value, with and without reload flag
    for (i = 0; i < 8; i = i + 1) wr(vals[i]);
    // load_zero_value, over nonzero values
    wr(32'h00000000);
    wr(32'h00000055);
    wr(32'h80000000);
    wr(32'h00000077);
    wr(32'h00000000);
    if (o_wb_stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] stall asserted");
    $display("PASS: [REQ_TIMER_VALUE_LOAD]");
    $finish;
  end
endmodule

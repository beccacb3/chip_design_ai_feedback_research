module tb_REQ_WB_STALL;
  localparam BW = 32;
  reg clk = 0, rst = 0, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] wdata = 0;
  wire ack, stall, o_int;
  wire [BW-1:0] rdata;
  integer i;
  integer checks = 0;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut (
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(wdata),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(rdata), .o_int(o_int));

  always #5 clk = ~clk;

  // Check stall at negedge, away from the posedge sampling
  always @(negedge clk) begin
    checks = checks + 1;
    if (stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall not 0 (value %b) at %0t", stall, $time);
  end

  task bus(input c, input s, input w, input [BW-1:0] d, input e);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; wdata = d; ce = e;
      @(negedge clk);
      #1;
      if (stall !== 1'b0)
        $fatal(1, "FAIL: [REQ_WB_STALL] stall asserted during bus op");
    end
  endtask

  initial begin
    #1;
    if (stall !== 1'b0 && stall !== 1'bx)
      $fatal(1, "FAIL: [REQ_WB_STALL] stall nonzero before reset");
    // Reset asserted
    rst = 1;
    repeat (3) @(negedge clk);
    if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall during reset");
    rst = 0;
    // Idle
    bus(0,0,0,0,0);
    // Write one-shot timer
    bus(1,1,1,32'd5,1);
    bus(0,0,0,0,1);
    // Read
    bus(1,1,0,0,1);
    // Write with auto-reload (MSB set)
    bus(1,1,1,32'h80000004,1);
    bus(0,0,0,0,1);
    repeat (20) bus(1,1,0,0,1);
    // Back-to-back writes
    for (i = 0; i < 8; i = i + 1) bus(1,1,1,i*3+1,1);
    // CE low
    bus(1,1,1,32'd3,0);
    bus(1,1,0,0,0);
    // Let the timer expire
    bus(1,1,1,32'd2,1);
    bus(0,0,0,0,1);
    repeat (10) bus(0,0,0,0,1);
    // Reset mid-operation
    rst = 1;
    bus(1,1,1,32'd7,1);
    rst = 0;
    // Random traffic
    for (i = 0; i < 300; i = i + 1)
      bus($random, $random, $random, $random, $random);
    bus(0,0,0,0,0);
    if (checks < 100) $fatal(1, "FAIL: [REQ_WB_STALL] too few checks");
    $display("PASS: [REQ_WB_STALL]");
    $finish;
  end
endmodule

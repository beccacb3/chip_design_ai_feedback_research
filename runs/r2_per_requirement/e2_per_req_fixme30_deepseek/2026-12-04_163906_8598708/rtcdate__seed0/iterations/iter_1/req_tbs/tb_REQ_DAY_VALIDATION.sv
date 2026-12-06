module tb_REQ_DAY_VALIDATION;
  // DUT signals
  logic i_clk = 0;
  logic i_ppd = 0;
  logic i_wb_cyc = 0;
  logic i_wb_stb = 0;
  logic i_wb_we = 0;
  logic [31:0] i_wb_data = 32'h0;
  logic o_wb_ack;
  logic o_wb_stall;
  logic [31:0] o_wb_data;

  // DUT instantiation
  rtcdate dut (
    .i_clk(i_clk),
    .i_ppd(i_ppd),
    .i_wb_cyc(i_wb_cyc),
    .i_wb_stb(i_wb_stb),
    .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data),
    .o_wb_ack(o_wb_ack),
    .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data)
  );

  // Clock generation
  always #5 i_clk = ~i_clk;

  // Task: perform Wishbone write
  task wb_write(input [31:0] data);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1;
      i_wb_stb = 1;
      i_wb_we = 1;
      i_wb_data = data;
      @(posedge i_clk);
      @(negedge i_clk);
      i_wb_cyc = 0;
      i_wb_stb = 0;
      i_wb_we = 0;
      i_wb_data = 32'h0;
    end
  endtask

  // Task: perform Wishbone read
  task wb_read(output [31:0] data);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1;
      i_wb_stb = 1;
      i_wb_we = 0;
      @(posedge i_clk);
      @(negedge i_clk);
      data = o_wb_data;
      i_wb_cyc = 0;
      i_wb_stb = 0;
    end
  endtask

  // Task: check day value after invalid write
  task check_day_reset(input [31:0] invalid_data, input string scenario);
    logic [31:0] read_data;
    begin
      wb_write(invalid_data);
      // Wait one clock for validation to occur
      @(posedge i_clk);
      @(negedge i_clk);
      wb_read(read_data);
      if (read_data[7:0] !== 8'h01) begin
        $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s: day not reset to 1, got %0d", scenario, read_data[7:0]);
      end
    end
  endtask

  initial begin
    // Initialize with valid date: day=15, month=6, year=2024
    wb_write(32'h20240615);
    
    // Test 1: day_zero - write day=0
    check_day_reset(32'h20240600, "day_zero");
    
    // Test 2: day_overflow - write day=32
    check_day_reset(32'h20240632, "day_overflow");
    
    // Test 3: day_bcd_invalid - write day=10 (BCD ones digit = 0, valid)
    // Test day=20 (BCD ones digit = 0, valid)
    // Test day=30 (BCD ones digit = 0, valid)
    // Test day=11 (BCD ones digit = 1, valid)
    // Test day=19 (BCD ones digit = 9, valid)
    // Test day=1A (BCD ones digit = 10, invalid - but hex 0x1A = 26 decimal)
    // For BCD invalid, we need day where ones digit > 9 in BCD
    // Day 0x0A = 10 decimal, but BCD ones digit = 0xA = 10 > 9
    // However, day=10 decimal is valid. We need day with BCD ones digit > 9
    // Day 0x1A = 26 decimal, BCD ones digit = 0xA = 10 > 9
    check_day_reset(32'h2024061A, "day_bcd_invalid");
    
    // Also test day=0x0A (10 decimal, but BCD ones digit = 0xA = 10 > 9)
    check_day_reset(32'h2024060A, "day_bcd_invalid_2");
    
    $display("PASS: [REQ_DAY_VALIDATION]");
    $finish;
  end

endmodule

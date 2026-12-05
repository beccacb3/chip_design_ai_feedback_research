module tb_REQ_DAY_VALIDATION;
  // DUT signals
  logic i_clk = 0;
  logic i_ppd = 0;
  logic i_wb_cyc = 0;
  logic i_wb_stb = 0;
  logic i_wb_we = 0;
  logic [31:0] i_wb_data = 0;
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

  // Task to perform Wishbone write
  task wb_write(input [31:0] data);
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
    i_wb_data = 0;
  endtask

  // Task to check day reset behavior
  task check_day_reset(input [7:0] day_value, input string scenario);
    // Write invalid day value
    wb_write({24'h0, day_value});
    
    // Wait for validation to occur - allow two clock edges for the
    // DUT to process the write and perform the validation reset
    @(posedge i_clk);
    @(posedge i_clk);
    #1;
    
    // Check day register reset to 1
    if (o_wb_data[7:0] !== 8'h01) begin
      $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s: day not reset to 1, got %0d", scenario, o_wb_data[7:0]);
    end
  endtask

  // Main test sequence
  initial begin
    // Wait for initial stabilization
    #20;
    
    // Test 1: day_zero - day value 0 should reset to 1
    check_day_reset(8'h00, "day_zero");
    
    // Test 2: day_overflow - day value 32 should reset to 1
    check_day_reset(8'h20, "day_overflow");
    
    // Test 3: day_bcd_invalid - day value with BCD ones digit > 9 (0x0A = 10)
    check_day_reset(8'h0A, "day_bcd_invalid");
    
    // All checks passed
    $display("PASS: [REQ_DAY_VALIDATION]");
    $finish;
  end

endmodule

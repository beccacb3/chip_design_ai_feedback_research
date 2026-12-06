`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
  parameter SIZE = 4;
  
  logic [SIZE-1:0] din;
  logic clk;
  logic rst;
  logic [SIZE-1:0] q;
  logic se;
  logic [SIZE-1:0] si;
  logic [SIZE-1:0] so;
  
  // DUT instantiation
  dffr_async #(.SIZE(SIZE)) dut (
    .din(din),
    .clk(clk),
    .rst(rst),
    .q(q),
    .se(se),
    .si(si),
    .so(so)
  );
  
  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end
  
  // Task to check reset behavior
  task check_reset(input string scenario);
    begin
      // Give time for async reset to propagate
      #1;
      if (q !== '0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q);
      end
      if (so !== '0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so);
      end
    end
  endtask
  
  // Task to setup non-reset state
  task setup_non_reset_state();
    begin
      // Initialize inputs
      rst = 0;
      se = 0;
      din = 'hA;  // Non-zero data
      si = 'h5;  // Non-zero scan data
      @(negedge clk);
      #1;
      // Load data in normal mode
      @(posedge clk);
      #1;
      // Verify data loaded
      if (q !== 'hA) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: Failed to load data, q=%0h", q);
      end
    end
  endtask
  
  // Test 1: Reset with clock low
  task test_reset_clock_low();
    begin
      $display("  Testing reset with clock low...");
      setup_non_reset_state();
      
      // Assert reset while clock is low
      @(negedge clk);
      rst = 1;
      check_reset("reset_clock_low");
      
      // Deassert reset
      rst = 0;
      @(negedge clk);
    end
  endtask
  
  // Test 2: Reset with clock high
  task test_reset_clock_high();
    begin
      $display("  Testing reset with clock high...");
      setup_non_reset_state();
      
      // Assert reset while clock is high
      @(posedge clk);
      #1;
      rst = 1;
      check_reset("reset_clock_high");
      
      // Deassert reset
      rst = 0;
      @(negedge clk);
    end
  endtask
  
  // Test 3: Reset in normal mode
  task test_reset_normal_mode();
    begin
      $display("  Testing reset in normal mode...");
      setup_non_reset_state();
      
      // Assert reset in normal mode (se=0)
      rst = 1;
      check_reset("reset_normal_mode");
      
      // Deassert reset
      rst = 0;
      @(negedge clk);
    end
  endtask
  
  // Test 4: Reset in scan mode
  task test_reset_scan_mode();
    begin
      $display("  Testing reset in scan mode...");
      setup_non_reset_state();
      
      // Switch to scan mode
      se = 1;
      @(negedge clk);
      #1;
      
      // Load scan data
      @(posedge clk);
      #1;
      if (q !== 'h5) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] scan setup: Failed to load scan data, q=%0h", q);
      end
      
      // Assert reset in scan mode
      rst = 1;
      check_reset("reset_scan_mode");
      
      // Deassert reset
      rst = 0;
      se = 0;
      @(negedge clk);
    end
  endtask
  
  // Main test sequence
  initial begin
    $display("Starting REQ_ASYNC_RESET tests...");
    
    // Initialize all inputs
    rst = 0;
    se = 0;
    din = '0;
    si = '0;
    
    // Wait for initial reset to settle
    #10;
    
    // Run all test scenarios
    test_reset_clock_low();
    test_reset_clock_high();
    test_reset_normal_mode();
    test_reset_scan_mode();
    
    // All tests passed
    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_ASYNC_RESET] Test timeout");
  end

endmodule

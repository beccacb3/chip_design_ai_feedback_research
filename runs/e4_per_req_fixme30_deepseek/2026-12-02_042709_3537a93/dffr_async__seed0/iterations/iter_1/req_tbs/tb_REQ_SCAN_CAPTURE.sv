`timescale 1ns/1ps

module tb_REQ_SCAN_CAPTURE;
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
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Task to apply stimulus and check
  task automatic check_scan_capture(input [SIZE-1:0] scan_in, input string scenario);
    // Apply scan inputs
    se = 1;
    si = scan_in;
    din = ~scan_in; // Different from scan input to verify selection
    rst = 0;
    
    // Wait for posedge clk
    @(posedge clk);
    #1; // Small delay to avoid race
    
    // Check q and so
    if (q !== scan_in) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q = %0h, expected %0h", scenario, q, scan_in);
    end
    if (so !== scan_in) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h", scenario, so, scan_in);
    end
    
    $display("INFO: [REQ_SCAN_CAPTURE] %s passed: q=%0h, so=%0h", scenario, q, so);
  endtask
  
  // Test sequence
  initial begin
    // Initialize inputs
    din = 0;
    rst = 1;
    se = 0;
    si = 0;
    
    // Apply reset
    #10;
    rst = 0;
    #10;
    
    // Scenario: scan_zero
    check_scan_capture(4'h0, "scan_zero");
    
    // Scenario: scan_nonzero
    check_scan_capture(4'hA, "scan_nonzero");
    
    // Scenario: scan_distinct_inputs
    // Test multiple distinct values
    check_scan_capture(4'h5, "scan_distinct_inputs_1");
    check_scan_capture(4'hF, "scan_distinct_inputs_2");
    check_scan_capture(4'h3, "scan_distinct_inputs_3");
    check_scan_capture(4'hC, "scan_distinct_inputs_4");
    
    // Additional check: verify normal operation still works after scan
    se = 0;
    din = 4'h7;
    @(posedge clk);
    #1;
    if (q !== 4'h7) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] normal operation after scan: q = %0h, expected 7", q);
    end
    
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test timeout");
  end

endmodule

`timescale 1ns/1ps

module tb_REQ_SCAN_CAPTURE;
  parameter SIZE = 4;
  
  // DUT signals
  logic [SIZE-1:0] din;
  logic clk;
  logic rst;
  logic [SIZE-1:0] q;
  logic se;
  logic [SIZE-1:0] si;
  logic [SIZE-1:0] so;
  
  // Expected values
  logic [SIZE-1:0] expected_q;
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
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
  
  // Task to apply reset
  task apply_reset();
    rst = 1;
    din = '0;
    se = 0;
    si = '0;
    @(negedge clk);
    rst = 0;
    @(negedge clk);
  endtask
  
  // Task to check scan capture
  task check_scan_capture(input [SIZE-1:0] scan_in, input string scenario);
    // Apply scan enable and scan input
    se = 1;
    si = scan_in;
    din = ~scan_in; // Different from scan input to verify selection
    @(negedge clk);
    @(posedge clk);
    #1; // Sample after clock edge
    
    // Check q captures si
    if (q !== scan_in) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q = %0h, expected %0h (scan capture failed)", scenario, q, scan_in);
    end
    
    // Check so follows q
    if (so !== q) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h (so != q)", scenario, so, q);
    end
    
    // Check so equals scan input
    if (so !== scan_in) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h (so != si)", scenario, so, scan_in);
    end
    
    // Disable scan mode
    se = 0;
    @(negedge clk);
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    din = '0;
    rst = 0;
    se = 0;
    si = '0;
    
    // Apply reset to initialize DUT
    apply_reset();
    
    // Verify reset state
    if (q !== '0) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Reset failed: q = %0h, expected 0", q);
    end
    
    // Scenario: scan_zero - capture all zeros
    check_scan_capture('0, "scan_zero");
    
    // Scenario: scan_nonzero - capture all ones
    check_scan_capture({SIZE{1'b1}}, "scan_nonzero");
    
    // Scenario: scan_distinct_inputs - capture various patterns
    check_scan_capture(4'b1010, "scan_distinct_inputs_1");
    check_scan_capture(4'b0101, "scan_distinct_inputs_2");
    check_scan_capture(4'b1100, "scan_distinct_inputs_3");
    check_scan_capture(4'b0011, "scan_distinct_inputs_4");
    
    // Additional edge case: capture after normal operation
    // First do normal capture
    se = 0;
    din = 4'b1111;
    @(negedge clk);
    @(posedge clk);
    #1;
    if (q !== 4'b1111) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Normal capture failed: q = %0h, expected 4'hF", q);
    end
    
    // Then scan capture different value
    check_scan_capture(4'b0001, "scan_after_normal");
    
    // Verify normal operation still works after scan
    se = 0;
    din = 4'b1010;
    @(negedge clk);
    @(posedge clk);
    #1;
    if (q !== 4'b1010) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Normal operation after scan failed: q = %0h, expected 4'hA", q);
    end
    
    // Verify so still follows q in normal mode
    if (so !== q) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so != q in normal mode: so = %0h, q = %0h", so, q);
    end
    
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Simulation timeout");
  end

endmodule

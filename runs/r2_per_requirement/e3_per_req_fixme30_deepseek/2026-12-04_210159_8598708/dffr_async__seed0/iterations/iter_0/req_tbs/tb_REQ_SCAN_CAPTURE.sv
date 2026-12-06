`timescale 1ns/1ps

module tb_REQ_SCAN_CAPTURE;
  parameter SIZE = 4;
  
  // DUT signals
  reg [SIZE-1:0] din;
  reg clk;
  reg rst;
  wire [SIZE-1:0] q;
  reg se;
  reg [SIZE-1:0] si;
  wire [SIZE-1:0] so;
  
  // Expected values
  reg [SIZE-1:0] expected_q;
  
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
    begin
      rst = 1;
      din = {SIZE{1'b0}};
      si = {SIZE{1'b0}};
      se = 0;
      @(negedge clk);
      #1;
      if (q !== {SIZE{1'b0}} || so !== {SIZE{1'b0}}) begin
        $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Reset failed: q=%0h, so=%0h", q, so);
      end
      rst = 0;
      @(negedge clk);
      #1;
    end
  endtask
  
  // Task to check scan capture
  task check_scan_capture(input [SIZE-1:0] scan_in, input [SIZE-1:0] expected);
    begin
      se = 1;
      si = scan_in;
      din = ~scan_in; // Ensure din is different to verify scan path
      @(negedge clk);
      #1;
      if (q !== expected) begin
        $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q mismatch: expected=%0h, actual=%0h", expected, q);
      end
      if (so !== expected) begin
        $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so mismatch: expected=%0h, actual=%0h", expected, so);
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    din = {SIZE{1'b0}};
    si = {SIZE{1'b0}};
    se = 0;
    rst = 0;
    expected_q = {SIZE{1'b0}};
    
    // Apply reset
    apply_reset();
    
    // Scenario: scan_zero
    // Test capturing all zeros
    expected_q = {SIZE{1'b0}};
    check_scan_capture({SIZE{1'b0}}, expected_q);
    
    // Scenario: scan_nonzero
    // Test capturing all ones
    expected_q = {SIZE{1'b1}};
    check_scan_capture({SIZE{1'b1}}, expected_q);
    
    // Test capturing alternating pattern
    expected_q = 4'b1010;
    check_scan_capture(4'b1010, expected_q);
    
    // Scenario: scan_distinct_inputs
    // Test multiple distinct scan inputs
    expected_q = 4'b0001;
    check_scan_capture(4'b0001, expected_q);
    
    expected_q = 4'b0010;
    check_scan_capture(4'b0010, expected_q);
    
    expected_q = 4'b0100;
    check_scan_capture(4'b0100, expected_q);
    
    expected_q = 4'b1000;
    check_scan_capture(4'b1000, expected_q);
    
    expected_q = 4'b1110;
    check_scan_capture(4'b1110, expected_q);
    
    expected_q = 4'b1101;
    check_scan_capture(4'b1101, expected_q);
    
    expected_q = 4'b1011;
    check_scan_capture(4'b1011, expected_q);
    
    expected_q = 4'b0111;
    check_scan_capture(4'b0111, expected_q);
    
    // Test with random pattern
    expected_q = 4'b1100;
    check_scan_capture(4'b1100, expected_q);
    
    // Verify reset still works after scan operations
    apply_reset();
    
    // Final check: ensure scan still works after reset
    expected_q = 4'b0101;
    check_scan_capture(4'b0101, expected_q);
    
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end
  
  // Monitor for unexpected changes
  always @(posedge clk) begin
    if (rst === 1'b0 && se === 1'b1) begin
      // Expected behavior is checked in the task
    end
  end
  
endmodule

module tb_REQ_WRAP;
  // DUT signals
  logic clk;
  logic reset;
  logic en;
  logic [3:0] q;
  
  // Clock generation: 10ns period
  initial clk = 0;
  always #5 clk = ~clk;
  
  // DUT instantiation
  counter4 dut (
    .clk(clk),
    .reset(reset),
    .en(en),
    .q(q)
  );
  
  // Task to apply reset
  task apply_reset;
    begin
      reset = 1;
      en = 0;
      @(posedge clk);
      #1; // Sample after edge
      if (q !== 4'h0) begin
        $fatal(1, "[REQ_WRAP] FAIL: Reset did not set q to 0, got %0d", q);
      end
      reset = 0;
      #1;
    end
  endtask
  
  // Task to clock with enable
  task clock_en;
    input logic enable;
    begin
      en = enable;
      @(posedge clk);
      #1; // Sample after edge
    end
  endtask
  
  // Task to check q value
  task check_q;
    input logic [3:0] expected;
    input string context;
    begin
      if (q !== expected) begin
        $fatal(1, "[REQ_WRAP] FAIL: %s - Expected q=%0d, got q=%0d", context, expected, q);
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    reset = 0;
    en = 0;
    #1;
    
    // Test 1: reaches_max_15 - Count from 0 to 15
    apply_reset;
    $display("[REQ_WRAP] Testing count to max (15)");
    
    // Count from 0 to 15
    for (int i = 0; i < 15; i++) begin
      clock_en(1);
      check_q(i+1, $sformatf("Counting up to 15, step %0d", i+1));
    end
    
    // Verify we reached 15
    check_q(4'hF, "Reached max value 15");
    $display("[REQ_WRAP] Reached max value 15 successfully");
    
    // Test 2: wrap_condition - Wrap from 15 to 0
    $display("[REQ_WRAP] Testing wrap from 15 to 0");
    
    // One more clock with enable should wrap to 0
    clock_en(1);
    check_q(4'h0, "Wrap from 15 to 0");
    $display("[REQ_WRAP] Wrap from 15 to 0 successful");
    
    // Test 3: Verify wrap continues correctly (0 -> 1)
    clock_en(1);
    check_q(4'h1, "After wrap, count continues to 1");
    
    // Test 4: Verify hold when disabled at max
    $display("[REQ_WRAP] Testing hold at max when disabled");
    
    // Count back to 15
    for (int i = 2; i < 15; i++) begin
      clock_en(1);
      check_q(i, $sformatf("Counting back to 15, step %0d", i));
    end
    
    // Now at 15, disable and check hold
    clock_en(0);
    check_q(4'hF, "Hold at 15 when disabled");
    
    // Multiple cycles with en=0 should hold at 15
    repeat (3) begin
      clock_en(0);
      check_q(4'hF, "Hold at 15 when disabled (repeat)");
    end
    
    // Re-enable and verify wrap still works
    clock_en(1);
    check_q(4'h0, "Wrap from 15 to 0 after hold");
    
    // Test 5: Verify wrap from 15 to 0 with reset in between
    $display("[REQ_WRAP] Testing wrap with reset");
    apply_reset;
    check_q(4'h0, "Reset after wrap test");
    
    // Count to 15 again
    for (int i = 0; i < 15; i++) begin
      clock_en(1);
      check_q(i+1, $sformatf("Counting to 15 for reset test, step %0d", i+1));
    end
    
    // Wrap with reset at same time (reset should take priority)
    reset = 1;
    en = 1;
    @(posedge clk);
    #1;
    check_q(4'h0, "Reset takes priority over wrap");
    reset = 0;
    
    // Final wrap test - count to 15 and wrap
    for (int i = 0; i < 15; i++) begin
      clock_en(1);
      check_q(i+1, $sformatf("Final count to 15, step %0d", i+1));
    end
    
    // Wrap one more time
    clock_en(1);
    check_q(4'h0, "Final wrap from 15 to 0");
    
    // All tests passed
    $display("PASS: [REQ_WRAP]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "[REQ_WRAP] FAIL: Testbench timeout");
  end

endmodule

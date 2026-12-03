module syncrstz_tb;

  // Parameters
  parameter RSYNCDEPTH = 2; // Example depth, can be adjusted

  // Inputs
  reg rstz;
  reg clk;
  reg iscanmode;
  reg iscanrstz;

  // Outputs
  wire srstz;

  // Instantiate the syncrstz module
  syncrstz uut (
    .rstz(rstz),
    .clk(clk),
    .iscanmode(iscanmode),
    .iscanrstz(iscanrstz),
    .srstz(srstz)
  );

  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk; // 100MHz clock

  // Task to wait for a number of clock cycles
  task wait_cycles(input integer num_cycles);
    integer i;
    for (i = 0; i < num_cycles; i = i + 1) begin
      @(posedge clk);
    end
  endtask

  // Testbench logic
  initial begin
    // Initialize inputs
    rstz = 1;
    iscanmode = 0;
    iscanrstz = 1;

    // Test 1: Normal operation, reset active
    rstz = 0;
    #10;
    if (srstz !== 0) $fatal(1, "FAIL: srstz should be 0 when rstz is active low");

    // Test 2: Normal operation, reset inactive
    rstz = 1;
    wait_cycles(RSYNCDEPTH + 1); // Wait for RSYNCDEPTH + 1 clock cycles
    if (srstz !== 1) $fatal(1, "FAIL: srstz should be 1 when rstz is inactive after synchronization");

    // Test 3: Scan mode, scan reset active
    iscanmode = 1;
    iscanrstz = 0;
    #10;
    if (srstz !== 0) $fatal(1, "FAIL: srstz should be 0 when iscanrstz is active low in scan mode");

    // Test 4: Scan mode, scan reset inactive
    iscanrstz = 1;
    #10;
    if (srstz !== 1) $fatal(1, "FAIL: srstz should be 1 when iscanrstz is inactive in scan mode");

    // Test 5: Transition from scan mode to normal mode
    iscanmode = 0;
    rstz = 0;
    #10;
    if (srstz !== 0) $fatal(1, "FAIL: srstz should be 0 when transitioning from scan to normal mode with rstz active low");

    // Test 6: Transition from normal mode to scan mode
    rstz = 1;
    iscanmode = 1;
    iscanrstz = 0;
    #10;
    if (srstz !== 0) $fatal(1, "FAIL: srstz should be 0 when transitioning from normal to scan mode with iscanrstz active low");

    // Test 7: Metastability check, ensure srstz stabilizes
    rstz = 0;
    #5;
    rstz = 1;
    wait_cycles(RSYNCDEPTH + 1); // Wait for RSYNCDEPTH + 1 clock cycles
    if (srstz !== 1) $fatal(1, "FAIL: srstz should stabilize to 1 after rstz goes inactive");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

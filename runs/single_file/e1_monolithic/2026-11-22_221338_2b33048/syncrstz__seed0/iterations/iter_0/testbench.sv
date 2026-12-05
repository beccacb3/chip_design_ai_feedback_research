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

  // Internal signals
  reg [RSYNCDEPTH:0] regrstz;
  wire wscanrstz;
  wire wsrstz;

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
    #20;
    if (srstz !== 1) $fatal(1, "FAIL: srstz should be 1 when rstz is inactive");

    // Test 3: Scan mode, scan reset active
    iscanmode = 1;
    iscanrstz = 0;
    #10;
    if (srstz !== 0) $fatal(1, "FAIL: srstz should be 0 when iscanrstz is active low in scan mode");

    // Test 4: Scan mode, scan reset inactive
    iscanrstz = 1;
    #20;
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
    #20;
    if (srstz !== 1) $fatal(1, "FAIL: srstz should stabilize to 1 after rstz goes inactive");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

module syncrstz (
  input wire rstz,
  input wire clk,
  input wire iscanmode,
  input wire iscanrstz,
  output wire srstz
);

  parameter RSYNCDEPTH = 2; // Example depth, can be adjusted

  // Internal signals
  wire wscanrstz;
  reg [RSYNCDEPTH:0] regrstz;
  wire wsrstz;

  // Reset Signal Selection
  assign wscanrstz = (iscanmode) ? iscanrstz : rstz;

  // Reset Synchronization
  always @(posedge clk or negedge wscanrstz) begin
    if (!wscanrstz)
      regrstz[0] <= 0;
    else
      regrstz[0] <= 1'b1;
  end

  always @(posedge clk) begin
    regrstz[RSYNCDEPTH:1] <= regrstz[RSYNCDEPTH-1:0];
  end

  // Output Generation
  assign wsrstz = &regrstz[RSYNCDEPTH:0];

  // Final Output Selection
  assign srstz = (iscanmode) ? iscanrstz : wsrstz;

endmodule

`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
  // DUT signals
  logic       BITVAL;
  logic       Enable;
  logic       CLK;
  logic       RST;
  logic [6:0] CRC;
  
  // Clock generation
  initial begin
    CLK = 0;
    forever #5 CLK = ~CLK;
  end
  
  // DUT instantiation
  CRC_7 dut (
    .BITVAL(BITVAL),
    .Enable(Enable),
    .CLK(CLK),
    .RST(RST),
    .CRC(CRC)
  );
  
  // Task to apply reset and check
  task automatic check_reset(input string scenario);
    // Apply reset
    RST = 1;
    // Drive other inputs to worst-case values
    BITVAL = 1'b1;
    Enable = 1'b1;
    // Wait for reset to take effect (async, but give time)
    #1;
    // Check reset value
    if (CRC !== 7'b0) begin
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC = %07b, expected 0000000", scenario, CRC);
    end
    // Deassert reset
    RST = 0;
    #1;
  endtask
  
  // Task to preload CRC with non-zero value
  task automatic preload_crc();
    // Reset first
    RST = 1;
    #1;
    RST = 0;
    // Load some bits to get non-zero CRC
    Enable = 1;
    BITVAL = 1'b1;
    @(posedge CLK);
    #1;
    BITVAL = 1'b0;
    @(posedge CLK);
    #1;
    BITVAL = 1'b1;
    @(posedge CLK);
    #1;
    // Verify we have non-zero CRC
    if (CRC === 7'b0) begin
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] preload failed to create non-zero CRC");
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize inputs
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    
    // Wait for initial stabilization
    #10;
    
    // Scenario 1: reset_asserted - basic reset check
    begin
      // Ensure CRC is non-zero first
      preload_crc();
      // Now check reset
      check_reset("reset_asserted");
    end
    
    // Scenario 2: reset_asserted_with_enable - reset while enable is high
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset with enable high
      RST = 1;
      Enable = 1;
      BITVAL = 1'b1;
      #1;
      if (CRC !== 7'b0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_enable: CRC = %07b, expected 0000000", CRC);
      end
      RST = 0;
      #1;
    end
    
    // Scenario 3: reset_asserted_with_bitval - reset while bitval is high
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset with bitval high
      RST = 1;
      Enable = 0;
      BITVAL = 1'b1;
      #1;
      if (CRC !== 7'b0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_bitval: CRC = %07b, expected 0000000", CRC);
      end
      RST = 0;
      #1;
    end
    
    // Additional check: reset priority over enable and bitval combined
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset with both enable and bitval high
      RST = 1;
      Enable = 1;
      BITVAL = 1'b1;
      #1;
      if (CRC !== 7'b0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_priority: CRC = %07b, expected 0000000", CRC);
      end
      RST = 0;
      #1;
    end
    
    // Check that reset is asynchronous (no clock edge needed)
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset without waiting for clock edge
      RST = 1;
      #1; // Small delay, no clock edge
      if (CRC !== 7'b0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] async_reset: CRC = %07b, expected 0000000", CRC);
      end
      RST = 0;
      #1;
    end
    
    // Check reset during clock edge (should still work)
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset just before clock edge
      RST = 1;
      @(posedge CLK);
      #1;
      if (CRC !== 7'b0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_at_edge: CRC = %07b, expected 0000000", CRC);
      end
      RST = 0;
      #1;
    end
    
    // Final check: after reset, CRC should remain 0 with enable high
    begin
      RST = 1;
      #1;
      RST = 0;
      Enable = 1;
      BITVAL = 1'b1;
      @(posedge CLK);
      #1;
      // CRC should be non-zero after processing a bit (not reset anymore)
      // This verifies reset released properly
      if (CRC === 7'b0) begin
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_release: CRC still 0 after processing bit");
      end
    end
    
    // All checks passed
    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_ASYNC_RESET] Test timeout");
  end

endmodule

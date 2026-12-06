module tb_REQ_FEEDBACK_COMPUTATION;

  // DUT signals
  reg BITVAL;
  reg Enable;
  reg CLK;
  reg RST;
  wire [6:0] CRC;

  // Instantiate the DUT
  CRC_7 dut (
    .BITVAL(BITVAL),
    .Enable(Enable),
    .CLK(CLK),
    .RST(RST),
    .CRC(CRC)
  );

  // Clock generation
  initial begin
    CLK = 0;
    forever #5 CLK = ~CLK; // 10 time units clock period
  end

  // Task to reset the DUT
  task reset_dut;
    begin
      RST = 1;
      #10; // Hold reset for a short duration
      RST = 0;
      #10; // Allow some time for the DUT to settle
    end
  endtask

  // Task to check the feedback computation
  task check_feedback(input logic expected_inv);
    begin
      // Check the inv signal
      if ((BITVAL ^ CRC[6]) !== expected_inv) begin
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Feedback computation mismatch");
      end
    end
  endtask

  // Test scenarios
  initial begin
    // Reset the DUT
    reset_dut();

    // Scenario 1: feedback_when_msb_zero_bitval_zero
    BITVAL = 0; Enable = 1; #10; // Set BITVAL and Enable
    check_feedback(0); // CRC[6] should be 0 initially

    // Scenario 2: feedback_when_msb_zero_bitval_one
    BITVAL = 1; #10; // Change BITVAL
    check_feedback(1); // CRC[6] should still be 0

    // Scenario 3: feedback_when_msb_one_bitval_zero
    BITVAL = 0; #10; // Change BITVAL
    check_feedback(1); // CRC[6] should be updated based on previous state

    // Scenario 4: feedback_when_msb_one_bitval_one
    BITVAL = 1; #10; // Change BITVAL
    check_feedback(0); // CRC[6] should be updated based on previous state

    // If all checks pass
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    $finish;
  end

endmodule

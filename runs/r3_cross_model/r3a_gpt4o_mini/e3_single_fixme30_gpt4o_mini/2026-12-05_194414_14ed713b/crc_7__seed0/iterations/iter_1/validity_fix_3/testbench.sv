module tb_CRC_7;

  // Parameters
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

  // Task to check CRC value
  task check_crc(input [6:0] expected_crc);
    if (CRC !== expected_crc) begin
      $fatal(1, "FAIL: CRC mismatch. Expected: %b, Got: %b", expected_crc, CRC);
    end
  endtask

  // Test procedure
  initial begin
    // Reset the DUT
    RST = 1;
    Enable = 0;
    BITVAL = 0;
    #10; // Wait for a clock cycle
    RST = 0;

    // Test case: [REQ_ASYNC_RESET]
    // Reset asserted
    RST = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000000); // Check reset state

    // Reset asserted with Enable
    RST = 1;
    Enable = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000000); // Check reset state

    // Reset asserted with BITVAL
    RST = 1;
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000000); // Check reset state

    // Test case: [REQ_ENABLE_GATING]
    // Disabled with BITVAL zero
    Enable = 0;
    BITVAL = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0000000); // CRC should remain 0

    // Disabled with BITVAL one
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000000); // CRC should remain 0

    // Disabled with non-zero CRC
    Enable = 1;
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000001); // CRC should update to 1
    Enable = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0000001); // CRC should remain 1

    // Test case: [REQ_FEEDBACK_COMPUTATION]
    // Feedback when msb zero, BITVAL zero
    Enable = 1;
    BITVAL = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0000001); // CRC should remain 1

    // Feedback when msb zero, BITVAL one
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000010'); // CRC should update

    // Feedback when msb one, BITVAL zero
    BITVAL = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0000011'); // CRC should update

    // Feedback when msb one, BITVAL one
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000100'); // CRC should update

    // Test case: [REQ_SHIFT_OPERATION]
    // Enabled shift with BITVAL zero
    BITVAL = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0000100); // CRC should remain

    // Enabled shift with BITVAL one
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000101'); // CRC should update

    // Enabled shift with CRC msb set
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0000110'); // CRC should update

    // Test case: [REQ_XOR_FEEDBACK_UPDATE]
    // Enabled feedback zero
    BITVAL = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0000111'); // CRC should update

    // Enabled feedback one
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0001000'); // CRC should update

    // Enabled feedback one from msb
    BITVAL = 1;
    #10; // Wait for a clock cycle
    check_crc(7'b0001001'); // CRC should update

    // Enabled feedback zero from both one
    BITVAL = 0;
    #10; // Wait for a clock cycle
    check_crc(7'b0001010'); // CRC should update

    // Final check
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule

module tb_REQ_SHIFT_OPERATION;

  // Parameters
  localparam CLK_PERIOD = 10; // Clock period in time units

  // DUT Signals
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
    forever #(CLK_PERIOD / 2) CLK = ~CLK;
  end

  // Task to reset the DUT
  task reset_dut;
    begin
      RST = 1;
      #(CLK_PERIOD) RST = 0; // Release reset after one clock cycle
    end
  endtask

  // Task to drive the DUT with a BITVAL and Enable
  task drive_crc(input bit val, input bit enable);
    begin
      BITVAL = val;
      Enable = enable;
      #(CLK_PERIOD); // Wait for one clock cycle
    end
  endtask

  // Check the CRC value against the expected value
  task check_crc(input [6:0] expected_crc);
    begin
      if (CRC !== expected_crc) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Expected CRC: %b, Got: %b", expected_crc, CRC);
      end
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;

    // Reset the DUT
    reset_dut;

    // Test case 1: Enabled shift with BITVAL = 0
    Enable = 1;
    drive_crc(1'b0, 1);
    check_crc(7'b0000000); // Expect CRC to remain 0

    // Test case 2: Enabled shift with BITVAL = 1
    drive_crc(1'b1, 1);
    check_crc(7'b0000001); // Expect CRC to change based on polynomial feedback

    // Test case 3: Enabled shift with CRC MSB set
    // Manually set CRC to a known state for this test
    RST = 1; #(CLK_PERIOD); RST = 0; // Reset
    Enable = 1;
    drive_crc(1'b1, 1); // First input
    drive_crc(1'b1, 1); // Second input
    check_crc(7'b0000001); // Check CRC after two inputs

    // Now check with the MSB set
    drive_crc(1'b0, 1); // Third input
    check_crc(7'b0000011); // Check CRC after three inputs

    // End of tests
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end

endmodule

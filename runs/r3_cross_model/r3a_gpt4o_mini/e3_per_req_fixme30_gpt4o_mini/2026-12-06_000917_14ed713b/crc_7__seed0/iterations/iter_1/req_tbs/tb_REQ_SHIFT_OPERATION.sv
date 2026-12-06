module tb_REQ_SHIFT_OPERATION;

  // Parameters
  localparam CLK_PERIOD = 10; // Clock period in time units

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
    forever #(CLK_PERIOD / 2) CLK = ~CLK;
  end

  // Task to reset the DUT
  task reset_dut;
    begin
      RST = 1;
      #(CLK_PERIOD);
      RST = 0;
      #(CLK_PERIOD);
    end
  endtask

  // Task to drive BITVAL and Enable
  task drive_inputs(input bit val, input bit enable);
    begin
      BITVAL = val;
      Enable = enable;
      #(CLK_PERIOD); // Wait for one clock cycle
    end
  endtask

  // Check CRC value against expected value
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

    // Reset DUT
    reset_dut();

    // Test enabled shift with BITVAL = 0
    Enable = 1;
    drive_inputs(1'b0, 1);
    check_crc(7'b0000000); // Expect CRC to remain 0

    // Shift with BITVAL = 1
    drive_inputs(1'b1, 1);
    check_crc(7'b0000001); // Expect CRC to change based on the polynomial

    // Shift with BITVAL = 0 again
    drive_inputs(1'b0, 1);
    check_crc(7'b0000001); // Expect CRC to remain the same

    // Shift with BITVAL = 1 again
    drive_inputs(1'b1, 1);
    check_crc(7'b0000010); // Expect CRC to change based on the polynomial

    // Check with CRC MSB set
    drive_inputs(1'b1, 1);
    check_crc(7'b0000011); // Expect CRC to change based on the polynomial

    // Additional checks for polynomial feedback
    drive_inputs(1'b0, 1);
    check_crc(7'b0000110); // Expect CRC to change based on the polynomial

    drive_inputs(1'b1, 1);
    check_crc(7'b0001110); // Expect CRC to change based on the polynomial

    // Finish the test
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end

endmodule

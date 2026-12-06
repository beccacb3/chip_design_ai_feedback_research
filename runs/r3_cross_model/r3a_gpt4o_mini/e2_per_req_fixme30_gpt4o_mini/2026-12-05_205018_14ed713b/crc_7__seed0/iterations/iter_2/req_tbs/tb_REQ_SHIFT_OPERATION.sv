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

  // Task to apply input and check CRC
  task check_crc(input logic [6:0] expected_crc);
    begin
      #(CLK_PERIOD); // Wait for the next clock edge
      if (CRC !== expected_crc) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC mismatch. Expected: %b, Got: %b", expected_crc, CRC);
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
    reset_dut;

    // Check initial CRC state after reset
    check_crc(7'b0000000); // CRC should be 0 after reset

    // Test enabled shift with BITVAL = 0
    Enable = 1;
    BITVAL = 0;
    #(CLK_PERIOD); // Wait for clock edge
    check_crc(7'b0000000); // CRC should remain the same

    // Shift operation with BITVAL = 1
    BITVAL = 1;
    #(CLK_PERIOD); // Wait for clock edge
    check_crc(7'b0000001); // Expected CRC after shifting with BITVAL = 1

    // Shift operation with BITVAL = 0 again
    BITVAL = 0;
    #(CLK_PERIOD); // Wait for clock edge
    check_crc(7'b0000010); // Expected CRC after shifting with BITVAL = 0

    // Shift operation with BITVAL = 1 again
    BITVAL = 1;
    #(CLK_PERIOD); // Wait for clock edge
    check_crc(7'b0000101); // Expected CRC after shifting with BITVAL = 1

    // Shift operation with BITVAL = 1 to set MSB
    BITVAL = 1; // Assuming this will set the MSB
    #(CLK_PERIOD); // Wait for clock edge
    check_crc(7'b0001011); // Expected CRC after shifting with BITVAL = 1

    // End of tests
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end

endmodule

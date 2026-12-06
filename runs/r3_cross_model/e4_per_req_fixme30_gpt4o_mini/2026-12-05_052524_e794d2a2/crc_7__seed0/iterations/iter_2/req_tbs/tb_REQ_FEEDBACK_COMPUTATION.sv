module tb_REQ_FEEDBACK_COMPUTATION;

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
      #(CLK_PERIOD);
      RST = 0;
      #(CLK_PERIOD);
    end
  endtask

  // Task to apply input and check expected CRC feedback
  task check_feedback(input logic expected_msb, input logic input_bit);
    logic inv;
    // Sample CRC output after clock edge
    #(CLK_PERIOD); // Wait for the next clock edge
    inv = input_bit ^ CRC[6]; // Calculate expected inv value
    // Check if the calculated inv matches the expected value
    if (inv !== (expected_msb ^ input_bit)) begin
      $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Feedback computation mismatch");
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

    // Enable CRC calculation
    Enable = 1;

    // Test cases
    // Case 1: feedback_when_msb_zero_bitval_zero
    BITVAL = 0; 
    #(CLK_PERIOD); // Wait for clock edge
    check_feedback(0, BITVAL); // CRC[6] should be 0

    // Case 2: feedback_when_msb_zero_bitval_one
    BITVAL = 1; 
    #(CLK_PERIOD); // Wait for clock edge
    check_feedback(0, BITVAL); // CRC[6] should be 0

    // Case 3: feedback_when_msb_one_bitval_zero
    BITVAL = 0; 
    #(CLK_PERIOD); // Wait for clock edge
    check_feedback(1, BITVAL); // CRC[6] should be 1

    // Case 4: feedback_when_msb_one_bitval_one
    BITVAL = 1; 
    #(CLK_PERIOD); // Wait for clock edge
    check_feedback(1, BITVAL); // CRC[6] should be 1

    // If all checks pass
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    $finish;
  end

endmodule

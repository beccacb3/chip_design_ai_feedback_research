`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;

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

    // Task to check CRC value
    task check_crc_value(input [6:0] expected_crc);
        if (CRC !== expected_crc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected CRC: %b, Got: %b", expected_crc, CRC); end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;

        // Test Case 1: Reset asserted
        RST = 1; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Check if CRC is reset to 0
        RST = 0; // Deassert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Ensure CRC is still 0 after reset

        // Test Case 2: Reset asserted with enable
        Enable = 1; // Enable CRC calculation
        RST = 1; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Check if CRC is reset to 0
        RST = 0; // Deassert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Ensure CRC is still 0 after reset

        // Test Case 3: Reset asserted with BITVAL
        RST = 1; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Check if CRC is reset to 0
        RST = 0; // Deassert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        BITVAL = 1; // Set BITVAL after reset
        Enable = 1; // Enable CRC calculation
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Ensure CRC is still 0 after reset

        // If all checks pass
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;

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
            #(CLK_PERIOD); // Allow time for reset to take effect
        end
    endtask

    // Task to apply stimulus
    task apply_stimulus(input bit bitval_input, input bit enable_input);
        begin
            BITVAL = bitval_input;
            Enable = enable_input;
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

    // Check function to compare expected and actual CRC values
    task check_crc(input [6:0] expected_crc);
        begin
            if (CRC !== expected_crc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] Expected CRC: %b, Got: %b", expected_crc, CRC); end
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

        // Test case 1: Disabled with BITVAL = 0
        apply_stimulus(1'b0, 1'b0); // Enable = 0
        check_crc(7'b0000000); // CRC should remain 0

        // Test case 2: Disabled with BITVAL = 1
        apply_stimulus(1'b1, 1'b0); // Enable = 0
        check_crc(7'b0000000); // CRC should remain 0

        // Test case 3: Disabled with non-zero CRC
        reset_dut(); // Reset to clear CRC
        apply_stimulus(1'b1, 1'b1); // Enable = 1, BITVAL = 1
        check_crc(7'b0000001); // CRC should be updated to 1
        apply_stimulus(1'b0, 1'b0); // Disable
        check_crc(7'b0000001); // CRC should remain 1

        // Test case 4: Continue with BITVAL = 0 and Enable = 0
        apply_stimulus(1'b0, 1'b0); // Enable = 0
        check_crc(7'b0000001); // CRC should still remain 1

        // Test case 5: Continue with BITVAL = 1 and Enable = 0
        apply_stimulus(1'b1, 1'b0); // Enable = 0
        check_crc(7'b0000001); // CRC should still remain 1

        // End of tests
        $display("PASS: [REQ_ENABLE_GATING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FEEDBACK_COMPUTATION =====
module tb_REQ_FEEDBACK_COMPUTATION;
    reg __req_done = 1'b0;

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
    logic actual_inv;
    actual_inv = BITVAL ^ CRC[6]; // Compute expected inv

    // Check if the computed inv matches the expected value
    if (actual_inv !== expected_inv) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Expected inv: %b, Actual inv: %b", expected_inv, actual_inv); end
    end
  endtask

  // Test scenarios
  initial begin
    // Reset DUT
    reset_dut;

    // Scenario 1: feedback_when_msb_zero_bitval_zero
    BITVAL = 0; Enable = 1; #10; // Set inputs
    check_feedback(0); // Expect inv to be 0 after CRC update

    // Scenario 2: feedback_when_msb_zero_bitval_one
    BITVAL = 1; #10; // Set inputs
    check_feedback(1); // Expect inv to be 1 after CRC update

    // Scenario 3: feedback_when_msb_one_bitval_zero
    BITVAL = 0; #10; // Set inputs
    check_feedback(1); // Expect inv to be 1 after CRC update

    // Scenario 4: feedback_when_msb_one_bitval_one
    BITVAL = 1; #10; // Set inputs
    check_feedback(0); // Expect inv to be 0 after CRC update

    // If all checks pass
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SHIFT_OPERATION =====
module tb_REQ_SHIFT_OPERATION;
    reg __req_done = 1'b0;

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC mismatch. Expected: %b, Got: %b", expected_crc, CRC); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_XOR_FEEDBACK_UPDATE =====
module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg __req_done = 1'b0;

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

    // Task to apply input and check expected CRC values
    task check_crc(input logic [6:0] expected_crc);
        begin
            if (CRC !== expected_crc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Expected CRC: %b, Got: %b", expected_crc, CRC); end
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Scenario 1: enabled_feedback_zero
        reset_dut();
        Enable = 1;
        BITVAL = 0; // Initial input
        #10; // Wait for clock edge
        check_crc(7'b0000000); // CRC should remain 0

        // Scenario 2: enabled_feedback_one
        BITVAL = 1; // Input 1
        #10; // Wait for clock edge
        check_crc(7'b0000001); // CRC should update to 1

        // Scenario 3: enabled_feedback_one_from_msb
        BITVAL = 1; // Input 1 again
        #10; // Wait for clock edge
        check_crc(7'b0000011); // CRC should update based on feedback (CRC[3] = CRC[2] XOR inv)

        // Scenario 4: enabled_feedback_zero_from_both_one
        BITVAL = 0; // Input 0
        #10; // Wait for clock edge
        check_crc(7'b0000010); // CRC should update based on feedback (CRC[0] = inv)

        // End of tests
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_ENABLE_GATING u_REQ_ENABLE_GATING();
    tb_REQ_FEEDBACK_COMPUTATION u_REQ_FEEDBACK_COMPUTATION();
    tb_REQ_SHIFT_OPERATION u_REQ_SHIFT_OPERATION();
    tb_REQ_XOR_FEEDBACK_UPDATE u_REQ_XOR_FEEDBACK_UPDATE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_ENABLE_GATING.__req_done && u_REQ_FEEDBACK_COMPUTATION.__req_done && u_REQ_SHIFT_OPERATION.__req_done && u_REQ_XOR_FEEDBACK_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

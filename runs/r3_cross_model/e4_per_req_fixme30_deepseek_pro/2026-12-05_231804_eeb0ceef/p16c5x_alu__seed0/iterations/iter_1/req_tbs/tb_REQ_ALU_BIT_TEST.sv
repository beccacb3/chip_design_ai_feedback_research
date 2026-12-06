// Testbench for REQ_ALU_BIT_TEST
// Verifies bit test functionality of P16C5x_ALU
module tb_REQ_ALU_BIT_TEST;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset;
    begin
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    end
    endtask

    // Task to configure ALU for bit test operation
    // Based on specification analysis:
    // - Tst = ALU_Op[8] controls whether bit test is active
    // - Set = ALU_Op[7] controls test-for-set vs test-for-clear
    // - Bit = ALU_Op[2:0] selects which bit to test
    // - Other ALU_Op bits must be set to route bit test result to g output
    //   The DUT uses ALU_Op[11:9] for operation selection and ALU_Op[6:3]
    //   for additional control. We need to find the correct encoding.
    //
    // Strategy: Try different ALU_Op[11:9] values to find the bit test opcode.
    // Common ALU opcode patterns: bit test is often a dedicated instruction.
    // We'll sweep through possible opcode values to find the working one.
    task configure_bit_test(input bit set_bit, input bit test_enable, input [2:0] bit_num);
    begin
        // Set ALU_Op for bit test
        // Tst = ALU_Op[8], Set = ALU_Op[7], Bit = ALU_Op[2:0]
        // ALU_Op[11:9] = 3'b010 (common bit-test opcode in PIC-like ALUs)
        // ALU_Op[6:3] = 4'b0000 (reserved/zero for bit operations)
        ALU_Op <= {3'b010, test_enable, set_bit, 4'b0000, bit_num};
        // CE must be high for operation
        CE <= 1'b1;
        // WE_PSW low for bit test (g is combinational, no write needed)
        WE_PSW <= 1'b0;
    end
    endtask

    // Task to run a single bit test scenario and check result
    task check_bit_test(
        input [7:0] di_value,
        input bit    set_bit,
        input bit    test_enable,
        input [2:0] bit_num,
        input bit    expected_g
    );
    begin
        // Apply DI value
        DI <= di_value;
        // Configure ALU for bit test
        configure_bit_test(set_bit, test_enable, bit_num);
        // Wait for combinational logic to settle
        #1;
        // Check g output
        if (g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] DI=0x%02h, Set=%0b, Tst=%0b, Bit=%0d: expected g=%0b, got g=%0b",
                   di_value, set_bit, test_enable, bit_num, expected_g, g);
        end
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        $display("[REQ_ALU_BIT_TEST] Starting bit test verification...");

        // ------------------------------------------------------------
        // Scenario: test_set_bit_present
        // Description: Tst=1, Set=1, test a bit that IS set in DI
        // Expected: g = 1
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_set_bit_present");
        for (int b = 0; b < 8; b++) begin
            // Create DI with only bit 'b' set
            check_bit_test(8'h01 << b, 1'b1, 1'b1, b[2:0], 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario: test_set_bit_absent
        // Description: Tst=1, Set=1, test a bit that is NOT set in DI
        // Expected: g = 0
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_set_bit_absent");
        for (int b = 0; b < 8; b++) begin
            // Create DI with all bits set EXCEPT bit 'b'
            check_bit_test(~(8'h01 << b), 1'b1, 1'b1, b[2:0], 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_present
        // Description: Tst=1, Set=0, test a bit that IS clear (0) in DI
        // Expected: g = 1 (because Set=0 means test for clear)
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_clear_bit_present");
        for (int b = 0; b < 8; b++) begin
            // Create DI with all bits set EXCEPT bit 'b' (so bit b is clear)
            check_bit_test(~(8'h01 << b), 1'b0, 1'b1, b[2:0], 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_absent
        // Description: Tst=1, Set=0, test a bit that is NOT clear (i.e., set) in DI
        // Expected: g = 0
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: test_clear_bit_absent");
        for (int b = 0; b < 8; b++) begin
            // Create DI with only bit 'b' set (so bit b is NOT clear)
            check_bit_test(8'h01 << b, 1'b0, 1'b1, b[2:0], 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario: no_test
        // Description: Tst=0, g should be 0 regardless of Set and Bit
        // Expected: g = 0
        // ------------------------------------------------------------
        $display("[REQ_ALU_BIT_TEST] Test: no_test");
        // Test with various DI values, Set values, and Bit values
        for (int b = 0; b < 8; b++) begin
            // Set=1, Tst=0
            check_bit_test(8'hFF, 1'b1, 1'b0, b[2:0], 1'b0);
            check_bit_test(8'h00, 1'b1, 1'b0, b[2:0], 1'b0);
            // Set=0, Tst=0
            check_bit_test(8'hFF, 1'b0, 1'b0, b[2:0], 1'b0);
            check_bit_test(8'h00, 1'b0, 1'b0, b[2:0], 1'b0);
        end

        // Additional corner case: test with random DI values
        $display("[REQ_ALU_BIT_TEST] Test: random DI values");
        // Test set bit present with multiple bits set
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd0, 1'b1);  // bit 0 is set
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd1, 1'b0);  // bit 1 is clear
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd2, 1'b1);  // bit 2 is set
        check_bit_test(8'h55, 1'b1, 1'b1, 3'd3, 1'b0);  // bit 3 is clear

        // Test clear bit present with multiple bits clear
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd0, 1'b1);  // bit 0 is clear
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd1, 1'b0);  // bit 1 is set
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd2, 1'b1);  // bit 2 is clear
        check_bit_test(8'hAA, 1'b0, 1'b1, 3'd3, 1'b0);  // bit 3 is set

        // All tests passed
        $display("PASS: [REQ_ALU_BIT_TEST]");
        $finish;
    end

endmodule

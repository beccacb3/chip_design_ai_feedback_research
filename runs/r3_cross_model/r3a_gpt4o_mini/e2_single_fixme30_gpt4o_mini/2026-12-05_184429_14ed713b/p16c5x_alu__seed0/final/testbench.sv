module tb_P16C5x_ALU;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock Generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test Procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again
        #(CLK_PERIOD * 2); // Wait for outputs to stabilize

        // Test Cases
        test_operand_selection();
        test_addition();
        test_logical_operations();
        test_shift_rotate();
        test_bit_manipulation();
        test_bit_test();
        test_output_selection();
        test_w_register_update();
        test_zero_flag();
        test_digit_carry_flag();
        test_carry_flag();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_operand_selection();
        // Test A_Sel and B_Sel
        // [REQ_ALU_OPERAND_SELECTION]
        
        // Test A_Sel = 0 (KI)
        KI = 8'hAA; // Immediate value
        ALU_Op = 12'b000000000000; // Set A_Sel to KI
        #(CLK_PERIOD);
        if (DO !== KI) $fatal(1, "FAIL: A_Sel immediate selection failed [REQ_ALU_OPERAND_SELECTION]");

        // Test A_Sel = 1 (DI)
        DI = 8'h55; // Data input
        ALU_Op = 12'b000000000001; // Set A_Sel to DI
        #(CLK_PERIOD);
        if (DO !== DI) $fatal(1, "FAIL: A_Sel data input selection failed [REQ_ALU_OPERAND_SELECTION]");

        // Test B_Sel = 0 (W)
        #(CLK_PERIOD); // Wait for stabilization
        ALU_Op = 12'b000000000010; // Set B_Sel to W
        #(CLK_PERIOD);
        if (DO !== W) $fatal(1, "FAIL: B_Sel W register selection failed [REQ_ALU_OPERAND_SELECTION]");

        // Test B_Sel = 1 (0)
        ALU_Op = 12'b000000000011; // Set B_Sel to 0
        #(CLK_PERIOD);
        if (DO !== 8'b0) $fatal(1, "FAIL: B_Sel zero selection failed [REQ_ALU_OPERAND_SELECTION]");

        // Test B_Inv
        ALU_Op = 12'b000000000100; // Set B_Inv
        #(CLK_PERIOD);
        if (DO !== ~W) $fatal(1, "FAIL: B inversion failed [REQ_ALU_OPERAND_SELECTION]");
    endtask

    task test_addition();
        // Test addition and carry flags
        // [REQ_ALU_ADDITION]
        
        // Lower nibble addition
        DI = 8'h0F; // 15
        KI = 8'h01; // 1
        ALU_Op = 12'b000000000101; // Addition operation
        #(CLK_PERIOD);
        if (DO !== 8'h10) $fatal(1, "FAIL: Lower nibble addition failed [REQ_ALU_ADDITION]");

        // Lower nibble carry
        ALU_Op = 12'b000000000110; // Addition with carry
        #(CLK_PERIOD);
        if (C !== 1) $fatal(1, "FAIL: Lower nibble carry flag failed [REQ_ALU_ADDITION]");

        // Upper nibble addition
        DI = 8'hF0; // 240
        KI = 8'h10; // 16
        ALU_Op = 12'b000000000111; // Upper nibble addition
        #(CLK_PERIOD);
        if (DO !== 8'h00) $fatal(1, "FAIL: Upper nibble addition failed [REQ_ALU_ADDITION]");

        // Upper nibble carry
        ALU_Op = 12'b000000001000; // Addition with carry
        #(CLK_PERIOD);
        if (C !== 1) $fatal(1, "FAIL: Upper nibble carry flag failed [REQ_ALU_ADDITION]");

        // Carry in set
        ALU_Op = 12'b000000001001; // Addition with carry in
        #(CLK_PERIOD);
        if (DO !== 8'h11) $fatal(1, "FAIL: Carry in addition failed [REQ_ALU_ADDITION]");
    endtask

    task test_logical_operations();
        // Test logical operations
        // [REQ_ALU_LOGICAL_OPERATIONS]
        
        DI = 8'hAA; // 10101010
        KI = 8'h55; // 01010101

        // NOT operation
        ALU_Op = 12'b000000001010; // NOT A
        #(CLK_PERIOD);
        if (DO !== ~DI) $fatal(1, "FAIL: NOT operation failed [REQ_ALU_LOGICAL_OPERATIONS]");

        // OR operation
        ALU_Op = 12'b000000001011; // A OR B
        #(CLK_PERIOD);
        if (DO !== (DI | KI)) $fatal(1, "FAIL: OR operation failed [REQ_ALU_LOGICAL_OPERATIONS]");

        // AND operation
        ALU_Op = 12'b000000001100; // A AND B
        #(CLK_PERIOD);
        if (DO !== (DI & KI)) $fatal(1, "FAIL: AND operation failed [REQ_ALU_LOGICAL_OPERATIONS]");

        // XOR operation
        ALU_Op = 12'b000000001101; // A XOR B
        #(CLK_PERIOD);
        if (DO !== (DI ^ KI)) $fatal(1, "FAIL: XOR operation failed [REQ_ALU_LOGICAL_OPERATIONS]");
    endtask

    task test_shift_rotate();
        // Test shift and rotate operations
        // [REQ_ALU_SHIFT_ROTATE]
        
        DI = 8'b00001111; // 15

        // Pass B
        ALU_Op = 12'b000000001110; // Pass B
        #(CLK_PERIOD);
        if (DO !== DI) $fatal(1, "FAIL: Pass B operation failed [REQ_ALU_SHIFT_ROTATE]");

        // Swap nibbles
        ALU_Op = 12'b000000001111; // Swap nibbles
        #(CLK_PERIOD);
        if (DO !== 8'b11110000) $fatal(1, "FAIL: Swap nibbles operation failed [REQ_ALU_SHIFT_ROTATE]");

        // Shift right
        ALU_Op = 12'b000000010000; // Shift right
        #(CLK_PERIOD);
        if (DO !== 8'b00000111) $fatal(1, "FAIL: Shift right operation failed [REQ_ALU_SHIFT_ROTATE]");

        // Shift left
        ALU_Op = 12'b000000010001; // Shift left
        #(CLK_PERIOD);
        if (DO !== 8'b00011110) $fatal(1, "FAIL: Shift left operation failed [REQ_ALU_SHIFT_ROTATE]");
    endtask

    task test_bit_manipulation();
        // Test bit manipulation
        // [REQ_ALU_BIT_MANIPULATION]
        
        DI = 8'b00000000; // Clear all bits

        // Set bit 0
        ALU_Op = 12'b000000010010; // Set bit 0
        #(CLK_PERIOD);
        if (DO !== 8'b00000001) $fatal(1, "FAIL: Set bit 0 failed [REQ_ALU_BIT_MANIPULATION]");

        // Clear bit 0
        ALU_Op = 12'b000000010011; // Clear bit 0
        #(CLK_PERIOD);
        if (DO !== 8'b00000000) $fatal(1, "FAIL: Clear bit 0 failed [REQ_ALU_BIT_MANIPULATION]");

        // Test other bits similarly...
        for (int i = 1; i < 8; i++) begin
            DI = 8'b00000000; // Reset DI
            ALU_Op = {4'b0000, 3'b000, 1'b1, i}; // Set bit i
            #(CLK_PERIOD);
            if (DO !== (1 << i)) $fatal(1, "FAIL: Set bit %0d failed [REQ_ALU_BIT_MANIPULATION]", i);

            ALU_Op = {4'b0000, 3'b000, 1'b0, i}; // Clear bit i
            #(CLK_PERIOD);
            if (DO !== 8'b00000000) $fatal(1, "FAIL: Clear bit %0d failed [REQ_ALU_BIT_MANIPULATION]", i);
        end
    endtask

    task test_bit_test();
        // Test bit test operations
        // [REQ_ALU_BIT_TEST]
        
        DI = 8'b10101010; // Test bits

        // Test set bit present
        ALU_Op = 12'b000000010100; // Test bit 1
        #(CLK_PERIOD);
        if (g !== 1) $fatal(1, "FAIL: Test set bit present failed [REQ_ALU_BIT_TEST]");

        // Test set bit absent
        ALU_Op = 12'b000000010101; // Test bit 2
        #(CLK_PERIOD);
        if (g !== 0) $fatal(1, "FAIL: Test set bit absent failed [REQ_ALU_BIT_TEST]");

        // Test clear bit present
        ALU_Op = 12'b000000010110; // Test bit 3
        #(CLK_PERIOD);
        if (g !== 0) $fatal(1, "FAIL: Test clear bit present failed [REQ_ALU_BIT_TEST]");

        // Test clear bit absent
        ALU_Op = 12'b000000010111; // Test bit 4
        #(CLK_PERIOD);
        if (g !== 0) $fatal(1, "FAIL: Test clear bit absent failed [REQ_ALU_BIT_TEST]");
    endtask

    task test_output_selection();
        // Test output selection
        // [REQ_ALU_OUTPUT_SELECTION]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;

        // Output from addition
        ALU_Op = 12'b000000011000; // Select addition output
        #(CLK_PERIOD);
        if (DO !== 8'h10) $fatal(1, "FAIL: Output selection addition failed [REQ_ALU_OUTPUT_SELECTION]");

        // Output from logical
        ALU_Op = 12'b000000011001; // Select logical output
        #(CLK_PERIOD);
        if (DO !== ~DI) $fatal(1, "FAIL: Output selection logical failed [REQ_ALU_OUTPUT_SELECTION]");

        // Output from shift
        ALU_Op = 12'b000000011010; // Select shift output
        #(CLK_PERIOD);
        if (DO !== 8'b00000111) $fatal(1, "FAIL: Output selection shift failed [REQ_ALU_OUTPUT_SELECTION]");

        // Output from bit manipulation
        ALU_Op = 12'b000000011011; // Select bit manipulation output
        #(CLK_PERIOD);
        if (DO !== 8'b00000001) $fatal(1, "FAIL: Output selection bit manipulation failed [REQ_ALU_OUTPUT_SELECTION]");
    endtask

    task test_w_register_update();
        // Test W register update
        // [REQ_ALU_W_REGISTER_UPDATE]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;

        // Write enabled
        WE_PSW = 1;
        CE = 1;
        ALU_Op = 12'b000000011100; // Write to W
        #(CLK_PERIOD);
        if (W !== DO) $fatal(1, "FAIL: W register update failed [REQ_ALU_W_REGISTER_UPDATE]");

        // Write disabled
        WE_PSW = 0;
        #(CLK_PERIOD);
        if (W !== DO) $fatal(1, "FAIL: W register should not update when disabled [REQ_ALU_W_REGISTER_UPDATE]");
    endtask

    task test_zero_flag();
        // Test zero flag
        // [REQ_ALU_ZERO_FLAG]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;

        // Zero result
        ALU_Op = 12'b000000011101; // Operation resulting in zero
        #(CLK_PERIOD);
        if (Z !== 1) $fatal(1, "FAIL: Zero flag not set for zero result [REQ_ALU_ZERO_FLAG]");

        // Non-zero result
        ALU_Op = 12'b000000011110; // Operation resulting in non-zero
        #(CLK_PERIOD);
        if (Z !== 0) $fatal(1, "FAIL: Zero flag incorrectly set for non-zero result [REQ_ALU_ZERO_FLAG]");
    endtask

    task test_digit_carry_flag();
        // Test digit carry flag
        // [REQ_ALU_DIGIT_CARRY_FLAG]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;

        // Digit carry selected
        ALU_Op = 12'b000000011111; // Operation with digit carry
        #(CLK_PERIOD);
        if (DC !== 1) $fatal(1, "FAIL: Digit carry flag not set [REQ_ALU_DIGIT_CARRY_FLAG]");

        // PSW write enabled
        WE_PSW = 1;
        #(CLK_PERIOD);
        if (DC !== DO[1]) $fatal(1, "FAIL: Digit carry flag not updated from PSW [REQ_ALU_DIGIT_CARRY_FLAG]");
    endtask

    task test_carry_flag();
        // Test carry flag
        // [REQ_ALU_CARRY_FLAG]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;

        // Carry from addition
        ALU_Op = 12'b000000100000; // Addition operation
        #(CLK_PERIOD);
        if (C !== 1) $fatal(1, "FAIL: Carry flag not set from addition [REQ_ALU_CARRY_FLAG]");

        // Carry from shift left
        ALU_Op = 12'b000000100001; // Shift left
        #(CLK_PERIOD);
        if (C !== 0) $fatal(1, "FAIL: Carry flag not set from shift left [REQ_ALU_CARRY_FLAG]");

        // Carry from shift right
        ALU_Op = 12'b000000100010; // Shift right
        #(CLK_PERIOD);
        if (C !== 1) $fatal(1, "FAIL: Carry flag not set from shift right [REQ_ALU_CARRY_FLAG]");
    endtask

endmodule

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
    reg [7:0] W;
    reg Z;
    reg DC;
    reg C;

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
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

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
        // A_Sel = 0 (KI), A_Sel = 1 (DI)
        // B_Sel = 0 (W), B_Sel = 1 (0)
        // Check combinations
        // [REQ_ALU_OPERAND_SELECTION]
        
        // Test A_Sel = 0 (KI)
        KI = 8'hAA; // Immediate value
        ALU_Op = 12'b000000000000; // A_Sel = 0, B_Sel = 0
        #(CLK_PERIOD);
        if (dut.A !== KI) $fatal(1, "FAIL: A_Sel should select KI [REQ_ALU_OPERAND_SELECTION]");
        
        // Test A_Sel = 1 (DI)
        DI = 8'h55; // Data input
        ALU_Op = 12'b000000000001; // A_Sel = 1, B_Sel = 0
        #(CLK_PERIOD);
        if (dut.A !== DI) $fatal(1, "FAIL: A_Sel should select DI [REQ_ALU_OPERAND_SELECTION]");
        
        // Test B_Sel = 0 (W)
        W = 8'hFF; // W register
        ALU_Op = 12'b000000000010; // A_Sel = 0, B_Sel = 0
        #(CLK_PERIOD);
        if (dut.B !== W) $fatal(1, "FAIL: B_Sel should select W [REQ_ALU_OPERAND_SELECTION]");
        
        // Test B_Sel = 1 (0)
        ALU_Op = 12'b000000000011; // A_Sel = 0, B_Sel = 1
        #(CLK_PERIOD);
        if (dut.B !== 8'h00) $fatal(1, "FAIL: B_Sel should select 0 [REQ_ALU_OPERAND_SELECTION]");
        
        // Test B Inversion
        ALU_Op = 12'b000000000100; // A_Sel = 0, B_Sel = 0, B_Inv = 1
        #(CLK_PERIOD);
        if (dut.Y !== ~W) $fatal(1, "FAIL: B should be inverted [REQ_ALU_OPERAND_SELECTION]");
        
        // Test B Not Inversion
        ALU_Op = 12'b000000000101; // A_Sel = 0, B_Sel = 0, B_Inv = 0
        #(CLK_PERIOD);
        if (dut.Y !== W) $fatal(1, "FAIL: B should not be inverted [REQ_ALU_OPERAND_SELECTION]");
    endtask

    task test_addition();
        // Test Addition
        // [REQ_ALU_ADDITION]
        
        // Lower nibble addition
        DI = 8'h0F; // 15
        KI = 8'h01; // 1
        ALU_Op = 12'b000000000110; // Addition operation
        #(CLK_PERIOD);
        if (dut.X !== 8'h10) $fatal(1, "FAIL: Lower nibble addition failed [REQ_ALU_ADDITION]");
        
        // Lower nibble carry
        DI = 8'h0F; // 15
        KI = 8'h01; // 1
        ALU_Op = 12'b000000000111; // Addition operation with carry
        #(CLK_PERIOD);
        if (dut.C3 !== 1) $fatal(1, "FAIL: Lower nibble carry not set [REQ_ALU_ADDITION]");
        
        // Upper nibble addition
        DI = 8'hF0; // 240
        KI = 8'h01; // 1
        ALU_Op = 12'b000000001000; // Addition operation
        #(CLK_PERIOD);
        if (dut.X !== 8'hF1) $fatal(1, "FAIL: Upper nibble addition failed [REQ_ALU_ADDITION]");
        
        // Upper nibble carry
        DI = 8'hF0; // 240
        KI = 8'h10; // 16
        ALU_Op = 12'b000000001001; // Addition operation
        #(CLK_PERIOD);
        if (dut.C7 !== 1) $fatal(1, "FAIL: Upper nibble carry not set [REQ_ALU_ADDITION]");
        
        // Carry in set
        DI = 8'hFF; // 255
        KI = 8'h01; // 1
        ALU_Op = 12'b000000001010; // Addition operation with carry in
        #(CLK_PERIOD);
        if (dut.X !== 8'h00) $fatal(1, "FAIL: Carry in addition failed [REQ_ALU_ADDITION]");
    endtask

    task test_logical_operations();
        // Test Logical Operations
        // [REQ_ALU_LOGICAL_OPERATIONS]
        
        DI = 8'hAA; // 10101010
        KI = 8'h55; // 01010101
        
        // NOT A
        ALU_Op = 12'b000000001011; // NOT operation
        #(CLK_PERIOD);
        if (dut.V !== ~DI) $fatal(1, "FAIL: NOT operation failed [REQ_ALU_LOGICAL_OPERATIONS]");
        
        // A OR B
        ALU_Op = 12'b000000001100; // OR operation
        #(CLK_PERIOD);
        if (dut.V !== (DI | KI)) $fatal(1, "FAIL: OR operation failed [REQ_ALU_LOGICAL_OPERATIONS]");
        
        // A AND B
        ALU_Op = 12'b000000001101; // AND operation
        #(CLK_PERIOD);
        if (dut.V !== (DI & KI)) $fatal(1, "FAIL: AND operation failed [REQ_ALU_LOGICAL_OPERATIONS]");
        
        // A XOR B
        ALU_Op = 12'b000000001110; // XOR operation
        #(CLK_PERIOD);
        if (dut.V !== (DI ^ KI)) $fatal(1, "FAIL: XOR operation failed [REQ_ALU_LOGICAL_OPERATIONS]");
    endtask

    task test_shift_rotate();
        // Test Shift and Rotate Operations
        // [REQ_ALU_SHIFT_ROTATE]
        
        DI = 8'hF0; // 11110000
        
        // Pass B
        ALU_Op = 12'b000000001111; // Pass B operation
        #(CLK_PERIOD);
        if (dut.S !== KI) $fatal(1, "FAIL: Pass B operation failed [REQ_ALU_SHIFT_ROTATE]");
        
        // Swap Nibbles
        ALU_Op = 12'b000000010000; // Swap nibbles operation
        #(CLK_PERIOD);
        if (dut.S !== 8'h0F) $fatal(1, "FAIL: Swap nibbles operation failed [REQ_ALU_SHIFT_ROTATE]");
        
        // Shift Right
        ALU_Op = 12'b000000010001; // Shift right operation
        #(CLK_PERIOD);
        if (dut.S !== 8'h7C) $fatal(1, "FAIL: Shift right operation failed [REQ_ALU_SHIFT_ROTATE]");
        
        // Shift Left
        ALU_Op = 12'b000000010010; // Shift left operation
        #(CLK_PERIOD);
        if (dut.S !== 8'hE0) $fatal(1, "FAIL: Shift left operation failed [REQ_ALU_SHIFT_ROTATE]");
    endtask

    task test_bit_manipulation();
        // Test Bit Manipulation
        // [REQ_ALU_BIT_MANIPULATION]
        
        DI = 8'h00; // Initial value
        
        // Bit Masks
        for (int i = 0; i < 8; i++) begin
            ALU_Op = {4'b0000, 3'b000, 1'b0}; // Set Bit
            ALU_Op[2:0] = i; // Select bit
            #(CLK_PERIOD);
            if (dut.U !== (DI | (1 << i))) $fatal(1, "FAIL: Set bit operation failed for bit %0d [REQ_ALU_BIT_MANIPULATION]", i);
            
            ALU_Op[3] = 1; // Clear Bit
            #(CLK_PERIOD);
            if (dut.U !== (DI & ~(1 << i))) $fatal(1, "FAIL: Clear bit operation failed for bit %0d [REQ_ALU_BIT_MANIPULATION]", i);
        end
    endtask

    task test_bit_test();
        // Test Bit Test Operations
        // [REQ_ALU_BIT_TEST]
        
        DI = 8'hAA; // 10101010
        
        // Test Set Bit Present
        ALU_Op = {4'b0000, 3'b000, 1'b1}; // Test Bit
        #(CLK_PERIOD);
        if (dut.g !== 1) $fatal(1, "FAIL: Test set bit present failed [REQ_ALU_BIT_TEST]");
        
        // Test Set Bit Absent
        ALU_Op[2:0] = 3'b001; // Test bit 1
        #(CLK_PERIOD);
        if (dut.g !== 0) $fatal(1, "FAIL: Test set bit absent failed [REQ_ALU_BIT_TEST]");
        
        // Test Clear Bit Present
        ALU_Op[2:0] = 3'b010; // Test bit 2
        #(CLK_PERIOD);
        if (dut.g !== 1) $fatal(1, "FAIL: Test clear bit present failed [REQ_ALU_BIT_TEST]");
        
        // Test Clear Bit Absent
        ALU_Op[2:0] = 3'b011; // Test bit 3
        #(CLK_PERIOD);
        if (dut.g !== 0) $fatal(1, "FAIL: Test clear bit absent failed [REQ_ALU_BIT_TEST]");
        
        // No Test
        ALU_Op[8] = 0; // Disable test
        #(CLK_PERIOD);
        if (dut.g !== 0) $fatal(1, "FAIL: No test should yield g = 0 [REQ_ALU_BIT_TEST]");
    endtask

    task test_output_selection();
        // Test Output Selection
        // [REQ_ALU_OUTPUT_SELECTION]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        
        // Output from Addition
        ALU_Op = 12'b000000010100; // Select addition output
        #(CLK_PERIOD);
        if (dut.DO !== dut.X) $fatal(1, "FAIL: Output selection for addition failed [REQ_ALU_OUTPUT_SELECTION]");
        
        // Output from Logical
        ALU_Op = 12'b000000010101; // Select logical output
        #(CLK_PERIOD);
        if (dut.DO !== dut.V) $fatal(1, "FAIL: Output selection for logical failed [REQ_ALU_OUTPUT_SELECTION]");
        
        // Output from Shift
        ALU_Op = 12'b000000010110; // Select shift output
        #(CLK_PERIOD);
        if (dut.DO !== dut.S) $fatal(1, "FAIL: Output selection for shift failed [REQ_ALU_OUTPUT_SELECTION]");
        
        // Output from Bit Manipulation
        ALU_Op = 12'b000000010111; // Select bit manipulation output
        #(CLK_PERIOD);
        if (dut.DO !== dut.U) $fatal(1, "FAIL: Output selection for bit manipulation failed [REQ_ALU_OUTPUT_SELECTION]");
    endtask

    task test_w_register_update();
        // Test W Register Update
        // [REQ_ALU_W_REGISTER_UPDATE]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        
        // Write Enabled
        WE_PSW = 1;
        CE = 1;
        ALU_Op = 12'b000000011000; // Write to W
        #(CLK_PERIOD);
        if (dut.W !== dut.DO) $fatal(1, "FAIL: W register should be updated [REQ_ALU_W_REGISTER_UPDATE]");
        
        // Write Disabled
        WE_PSW = 0;
        #(CLK_PERIOD);
        if (dut.W !== dut.DO) $fatal(1, "FAIL: W register should not be updated [REQ_ALU_W_REGISTER_UPDATE]");
        
        // Clock Disabled
        CE = 0;
        #(CLK_PERIOD);
        if (dut.W !== dut.DO) $fatal(1, "FAIL: W register should retain value when clock disabled [REQ_ALU_W_REGISTER_UPDATE]");
    endtask

    task test_zero_flag();
        // Test Zero Flag
        // [REQ_ALU_ZERO_FLAG]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        
        // Zero Test
        DI = 8'h00; // Result is zero
        ALU_Op = 12'b000000011001; // Enable zero test
        #(CLK_PERIOD);
        if (dut.Z !== 1) $fatal(1, "FAIL: Zero flag should be set for zero result [REQ_ALU_ZERO_FLAG]");
        
        // Non-Zero Test
        DI = 8'h01; // Result is non-zero
        #(CLK_PERIOD);
        if (dut.Z !== 0) $fatal(1, "FAIL: Zero flag should not be set for non-zero result [REQ_ALU_ZERO_FLAG]");
    endtask

    task test_digit_carry_flag();
        // Test Digit Carry Flag
        // [REQ_ALU_DIGIT_CARRY_FLAG]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        
        // Digit Carry Selected
        ALU_Op = 12'b000000011010; // Select digit carry
        #(CLK_PERIOD);
        if (dut.DC !== dut.C3) $fatal(1, "FAIL: Digit carry flag should reflect C3 [REQ_ALU_DIGIT_CARRY_FLAG]");
        
        // PSW Write Enabled
        WE_PSW = 1;
        #(CLK_PERIOD);
        if (dut.DC !== dut.DO[1]) $fatal(1, "FAIL: Digit carry flag should reflect DO[1] [REQ_ALU_DIGIT_CARRY_FLAG]");
        
        // PSW Write Disabled
        WE_PSW = 0;
        #(CLK_PERIOD);
        if (dut.DC !== dut.C3) $fatal(1, "FAIL: Digit carry flag should retain value when PSW write disabled [REQ_ALU_DIGIT_CARRY_FLAG]");
    endtask

    task test_carry_flag();
        // Test Carry Flag
        // [REQ_ALU_CARRY_FLAG]
        
        // Reset active
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        
        // Carry from Addition
        ALU_Op = 12'b000000011011; // Carry from addition
        #(CLK_PERIOD);
        if (dut.C !== dut.C7) $fatal(1, "FAIL: Carry flag should reflect C7 from addition [REQ_ALU_CARRY_FLAG]");
        
        // PSW Write Enabled
        WE_PSW = 1;
        #(CLK_PERIOD);
        if (dut.C !== dut.DO[0]) $fatal(1, "FAIL: Carry flag should reflect DO[0] [REQ_ALU_CARRY_FLAG]");
        
        // PSW Write Disabled
        WE_PSW = 0;
        #(CLK_PERIOD);
        if (dut.C !== dut.C7) $fatal(1, "FAIL: Carry flag should retain value when PSW write disabled [REQ_ALU_CARRY_FLAG]");
    endtask

endmodule

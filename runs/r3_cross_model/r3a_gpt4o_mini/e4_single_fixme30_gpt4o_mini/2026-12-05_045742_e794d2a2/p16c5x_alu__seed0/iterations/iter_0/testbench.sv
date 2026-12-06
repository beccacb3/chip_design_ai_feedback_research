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
        KI = 8'hAA; DI = 8'h55; ALU_Op = 12'b000000000000; // A_Sel = 0, B_Sel = 0
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'hAA) $fatal(1, "FAIL: A_Sel = 0, B_Sel = 0");

        // Test A_Sel = 1 (DI)
        ALU_Op = 12'b000000000001; // A_Sel = 1, B_Sel = 0
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h55) $fatal(1, "FAIL: A_Sel = 1, B_Sel = 0");

        // Test B_Sel = 1 (0)
        ALU_Op = 12'b000000000010; // A_Sel = 0, B_Sel = 1
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'hAA) $fatal(1, "FAIL: A_Sel = 0, B_Sel = 1");

        // Test B_Sel = 1 (0) with A_Sel = 1 (DI)
        ALU_Op = 12'b000000000011; // A_Sel = 1, B_Sel = 1
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h55) $fatal(1, "FAIL: A_Sel = 1, B_Sel = 1");
    endtask

    task test_addition();
        // Test addition and carry flags
        // [REQ_ALU_ADDITION]
        
        // Lower nibble addition
        DI = 8'h0F; KI = 8'h01; ALU_Op = 12'b000000100000; // Add with carry
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h10) $fatal(1, "FAIL: Lower nibble addition failed");

        // Check carry flags
        if (C !== 1) $fatal(1, "FAIL: Carry flag not set");

        // Upper nibble addition
        DI = 8'hF0; KI = 8'h10; ALU_Op = 12'b000000100000; // Add with carry
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h00) $fatal(1, "FAIL: Upper nibble addition failed");

        // Check digit carry
        if (DC !== 1) $fatal(1, "FAIL: Digit carry flag not set");
    endtask

    task test_logical_operations();
        // Test logical operations
        // [REQ_ALU_LOGICAL_OPERATIONS]
        
        DI = 8'hAA; KI = 8'h55;

        // NOT operation
        ALU_Op = 12'b000000000100; // NOT A
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h55) $fatal(1, "FAIL: NOT operation failed");

        // OR operation
        ALU_Op = 12'b000000000101; // A OR B
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'hFF) $fatal(1, "FAIL: OR operation failed");

        // AND operation
        ALU_Op = 12'b000000000110; // A AND B
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h00) $fatal(1, "FAIL: AND operation failed");

        // XOR operation
        ALU_Op = 12'b000000000111; // A XOR B
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'hFF) $fatal(1, "FAIL: XOR operation failed");
    endtask

    task test_shift_rotate();
        // Test shift and rotate operations
        // [REQ_ALU_SHIFT_ROTATE]
        
        DI = 8'hF0; // 1111 0000

        // Shift right
        ALU_Op = 12'b000000001000; // Shift right
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h78) $fatal(1, "FAIL: Shift right failed");

        // Shift left
        ALU_Op = 12'b000000001001; // Shift left
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'hE0) $fatal(1, "FAIL: Shift left failed");

        // Swap nibbles
        ALU_Op = 12'b000000001010; // Swap nibbles
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h0F) $fatal(1, "FAIL: Swap nibbles failed");
    endtask

    task test_bit_manipulation();
        // Test bit manipulation
        // [REQ_ALU_BIT_MANIPULATION]
        
        DI = 8'h00; // 0000 0000

        // Set bit 0
        ALU_Op = 12'b000000010000; // Set bit 0
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h01) $fatal(1, "FAIL: Set bit 0 failed");

        // Clear bit 0
        ALU_Op = 12'b000000010001; // Clear bit 0
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h00) $fatal(1, "FAIL: Clear bit 0 failed");
    endtask

    task test_bit_test();
        // Test bit test operations
        // [REQ_ALU_BIT_TEST]
        
        DI = 8'hAA; // 1010 1010

        // Test bit 0 (should be 0)
        ALU_Op = 12'b000000100000; // Test bit 0
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (g !== 0) $fatal(1, "FAIL: Test bit 0 failed");

        // Test bit 1 (should be 1)
        ALU_Op = 12'b000000100001; // Test bit 1
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (g !== 1) $fatal(1, "FAIL: Test bit 1 failed");
    endtask

    task test_output_selection();
        // Test output selection
        // [REQ_ALU_OUTPUT_SELECTION]
        
        DI = 8'hAA; KI = 8'h55;

        // Select addition output
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'hFF) $fatal(1, "FAIL: Output selection for addition failed");

        // Select logical output
        ALU_Op = 12'b000000000100; // Logical NOT
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h55) $fatal(1, "FAIL: Output selection for logical operation failed");

        // Select shift output
        ALU_Op = 12'b000000001000; // Shift right
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h78) $fatal(1, "FAIL: Output selection for shift operation failed");

        // Select bit manipulation output
        ALU_Op = 12'b000000010000; // Set bit 0
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DO !== 8'h01) $fatal(1, "FAIL: Output selection for bit manipulation failed");
    endtask

    task test_w_register_update();
        // Test W register update
        // [REQ_ALU_W_REGISTER_UPDATE]
        
        Rst = 1; 
        #(CLK_PERIOD) Rst = 0; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; WE_PSW = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (W !== 8'hFF) $fatal(1, "FAIL: W register update failed");

        // Disable write
        WE_PSW = 0; 
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (W !== 8'hFF) $fatal(1, "FAIL: W register should not update when write disabled");
    endtask

    task test_zero_flag();
        // Test zero flag
        // [REQ_ALU_ZERO_FLAG]
        
        Rst = 1; 
        #(CLK_PERIOD) Rst = 0; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (Z !== 0) $fatal(1, "FAIL: Zero flag should be cleared after reset");

        // Test zero result
        DI = 8'h00; KI = 8'h00; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (Z !== 1) $fatal(1, "FAIL: Zero flag should be set for zero result");

        // Test non-zero result
        DI = 8'h01; KI = 8'h00; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (Z !== 0) $fatal(1, "FAIL: Zero flag should not be set for non-zero result");
    endtask

    task test_digit_carry_flag();
        // Test digit carry flag
        // [REQ_ALU_DIGIT_CARRY_FLAG]
        
        Rst = 1; 
        #(CLK_PERIOD) Rst = 0; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DC !== 0) $fatal(1, "FAIL: Digit carry flag should be cleared after reset");

        // Test carry from addition
        DI = 8'h0F; KI = 8'h01; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (DC !== 1) $fatal(1, "FAIL: Digit carry flag should be set for carry from addition");
    endtask

    task test_carry_flag();
        // Test carry flag
        // [REQ_ALU_CARRY_FLAG]
        
        Rst = 1; 
        #(CLK_PERIOD) Rst = 0; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (C !== 0) $fatal(1, "FAIL: Carry flag should be cleared after reset");

        // Test carry from addition
        DI = 8'hFF; KI = 8'h01; 
        ALU_Op = 12'b000000000000; // Addition
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (C !== 1) $fatal(1, "FAIL: Carry flag should be set for carry from addition");

        // Test carry from shift right
        DI = 8'h80; 
        ALU_Op = 12'b000000001000; // Shift right
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (C !== 1) $fatal(1, "FAIL: Carry flag should be set for shift right");

        // Test carry from shift left
        DI = 8'h40; 
        ALU_Op = 12'b000000001001; // Shift left
        #(CLK_PERIOD) CE = 1; 
        #(CLK_PERIOD) CE = 0; 
        if (C !== 0) $fatal(1, "FAIL: Carry flag should not be set for shift left");
    endtask

endmodule

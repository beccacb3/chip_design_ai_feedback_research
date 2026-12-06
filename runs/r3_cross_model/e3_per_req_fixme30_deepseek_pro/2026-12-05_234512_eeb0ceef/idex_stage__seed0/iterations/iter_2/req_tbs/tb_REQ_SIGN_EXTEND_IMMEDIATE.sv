// Testbench for REQ_SIGN_EXTEND_IMMEDIATE
// Verifies that the 17-bit sign-extended immediate value is correctly
// extended to 32 bits based on its sign bit (bit 16).
module tb_REQ_SIGN_EXTEND_IMMEDIATE;

    // DUT signals
    logic        clock;
    logic        reset;
    logic        ID_Flush;
    logic        ID_Stall;
    logic        EX_Stall;
    logic        ID_Link;
    logic        ID_RegDst;
    logic        ID_ALUSrcImm;
    logic [4:0]  ID_ALUOp;
    logic        ID_Movn;
    logic        ID_Movz;
    logic        ID_LLSC;
    logic        ID_MemRead;
    logic        ID_MemWrite;
    logic        ID_MemByte;
    logic        ID_MemHalf;
    logic        ID_MemSignExtend;
    logic        ID_Left;
    logic        ID_Right;
    logic        ID_RegWrite;
    logic        ID_MemtoReg;
    logic        ID_ReverseEndian;
    logic [4:0]  ID_Rs;
    logic [4:0]  ID_Rt;
    logic        ID_WantRsByEX;
    logic        ID_NeedRsByEX;
    logic        ID_WantRtByEX;
    logic        ID_NeedRtByEX;
    logic        ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic        ID_IsBDS;
    logic        ID_Trap;
    logic        ID_TrapCond;
    logic        ID_EX_CanErr;
    logic        ID_M_CanErr;
    logic [31:0] ID_ReadData1;
    logic [31:0] ID_ReadData2;
    logic [16:0] ID_SignExtImm;

    // DUT outputs
    logic        EX_Link;
    logic [1:0]  EX_LinkRegDst;
    logic        EX_ALUSrcImm;
    logic [4:0]  EX_ALUOp;
    logic        EX_Movn;
    logic        EX_Movz;
    logic        EX_LLSC;
    logic        EX_MemRead;
    logic        EX_MemWrite;
    logic        EX_MemByte;
    logic        EX_MemHalf;
    logic        EX_MemSignExtend;
    logic        EX_Left;
    logic        EX_Right;
    logic        EX_RegWrite;
    logic        EX_MemtoReg;
    logic        EX_ReverseEndian;
    logic [4:0]  EX_Rs;
    logic [4:0]  EX_Rt;
    logic        EX_WantRsByEX;
    logic        EX_NeedRsByEX;
    logic        EX_WantRtByEX;
    logic        EX_NeedRtByEX;
    logic        EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic        EX_IsBDS;
    logic        EX_Trap;
    logic        EX_TrapCond;
    logic        EX_EX_CanErr;
    logic        EX_M_CanErr;
    logic [31:0] EX_ReadData1;
    logic [31:0] EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0]  EX_Rd;
    logic [4:0]  EX_Shamt;

    // DUT instantiation
    IDEX_Stage dut (
        .clock           (clock),
        .reset           (reset),
        .ID_Flush        (ID_Flush),
        .ID_Stall        (ID_Stall),
        .EX_Stall        (EX_Stall),
        .ID_Link         (ID_Link),
        .ID_RegDst       (ID_RegDst),
        .ID_ALUSrcImm    (ID_ALUSrcImm),
        .ID_ALUOp        (ID_ALUOp),
        .ID_Movn         (ID_Movn),
        .ID_Movz         (ID_Movz),
        .ID_LLSC         (ID_LLSC),
        .ID_MemRead      (ID_MemRead),
        .ID_MemWrite     (ID_MemWrite),
        .ID_MemByte      (ID_MemByte),
        .ID_MemHalf      (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left         (ID_Left),
        .ID_Right        (ID_Right),
        .ID_RegWrite     (ID_RegWrite),
        .ID_MemtoReg     (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs           (ID_Rs),
        .ID_Rt           (ID_Rt),
        .ID_WantRsByEX   (ID_WantRsByEX),
        .ID_NeedRsByEX   (ID_NeedRsByEX),
        .ID_WantRtByEX   (ID_WantRtByEX),
        .ID_NeedRtByEX   (ID_NeedRtByEX),
        .ID_KernelMode   (ID_KernelMode),
        .ID_RestartPC    (ID_RestartPC),
        .ID_IsBDS        (ID_IsBDS),
        .ID_Trap         (ID_Trap),
        .ID_TrapCond     (ID_TrapCond),
        .ID_EX_CanErr    (ID_EX_CanErr),
        .ID_M_CanErr     (ID_M_CanErr),
        .ID_ReadData1    (ID_ReadData1),
        .ID_ReadData2    (ID_ReadData2),
        .ID_SignExtImm   (ID_SignExtImm),
        .EX_Link         (EX_Link),
        .EX_LinkRegDst   (EX_LinkRegDst),
        .EX_ALUSrcImm    (EX_ALUSrcImm),
        .EX_ALUOp        (EX_ALUOp),
        .EX_Movn         (EX_Movn),
        .EX_Movz         (EX_Movz),
        .EX_LLSC         (EX_LLSC),
        .EX_MemRead      (EX_MemRead),
        .EX_MemWrite     (EX_MemWrite),
        .EX_MemByte      (EX_MemByte),
        .EX_MemHalf      (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left         (EX_Left),
        .EX_Right        (EX_Right),
        .EX_RegWrite     (EX_RegWrite),
        .EX_MemtoReg     (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs           (EX_Rs),
        .EX_Rt           (EX_Rt),
        .EX_WantRsByEX   (EX_WantRsByEX),
        .EX_NeedRsByEX   (EX_NeedRsByEX),
        .EX_WantRtByEX   (EX_WantRtByEX),
        .EX_NeedRtByEX   (EX_NeedRtByEX),
        .EX_KernelMode   (EX_KernelMode),
        .EX_RestartPC    (EX_RestartPC),
        .EX_IsBDS        (EX_IsBDS),
        .EX_Trap         (EX_Trap),
        .EX_TrapCond     (EX_TrapCond),
        .EX_EX_CanErr    (EX_EX_CanErr),
        .EX_M_CanErr     (EX_M_CanErr),
        .EX_ReadData1    (EX_ReadData1),
        .EX_ReadData2    (EX_ReadData2),
        .EX_SignExtImm   (EX_SignExtImm),
        .EX_Rd           (EX_Rd),
        .EX_Shamt        (EX_Shamt)
    );

    // Clock generation: 10 time units period
    always #5 clock = ~clock;

    // Task to initialize all inputs to default inactive state
    task automatic init_inputs();
        ID_Flush         = 1'b0;
        ID_Stall         = 1'b0;
        EX_Stall         = 1'b0;
        ID_Link          = 1'b0;
        ID_RegDst        = 1'b0;
        ID_ALUSrcImm     = 1'b0;
        ID_ALUOp         = 5'b0;
        ID_Movn          = 1'b0;
        ID_Movz          = 1'b0;
        ID_LLSC          = 1'b0;
        ID_MemRead       = 1'b0;
        ID_MemWrite      = 1'b0;
        ID_MemByte       = 1'b0;
        ID_MemHalf       = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left          = 1'b0;
        ID_Right         = 1'b0;
        ID_RegWrite      = 1'b0;
        ID_MemtoReg      = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs            = 5'b0;
        ID_Rt            = 5'b0;
        ID_WantRsByEX    = 1'b0;
        ID_NeedRsByEX    = 1'b0;
        ID_WantRtByEX    = 1'b0;
        ID_NeedRtByEX    = 1'b0;
        ID_KernelMode    = 1'b0;
        ID_RestartPC     = 32'b0;
        ID_IsBDS         = 1'b0;
        ID_Trap          = 1'b0;
        ID_TrapCond      = 1'b0;
        ID_EX_CanErr     = 1'b0;
        ID_M_CanErr      = 1'b0;
        ID_ReadData1     = 32'b0;
        ID_ReadData2     = 32'b0;
        ID_SignExtImm    = 17'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to drive a test vector and check the result.
    // Drives inputs on negedge, waits one full posedge for DUT to sample,
    // then checks output after a small delay to allow combinational propagation.
    task automatic test_sign_extend(
        input [16:0] imm_in,
        input [31:0] expected_out,
        input string description
    );
        // Drive inputs on negedge to avoid races with DUT's posedge sampling
        @(negedge clock);

        ID_SignExtImm = imm_in;
        ID_Stall      = 1'b0;
        EX_Stall      = 1'b0;
        ID_Flush      = 1'b0;

        // Wait for the posedge where DUT samples the new input
        @(posedge clock);

        // Wait a small delta to allow combinational outputs to settle
        #1;

        // Check the output
        if (EX_SignExtImm !== expected_out) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %s: input=0x%05x, expected=0x%08x, got=0x%08x",
                   description, imm_in, expected_out, EX_SignExtImm);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock and inputs
        clock = 1'b0;
        init_inputs();

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: Positive immediate (bit 16 = 0)
        // Upper 15 bits should be filled with 0s
        // ------------------------------------------------------------
        test_sign_extend(
            17'h00000,          // input: all zeros
            32'h00000000,       // expected: zero-extended
            "positive_immediate_zero"
        );

        test_sign_extend(
            17'h00001,          // input: smallest positive
            32'h00000001,       // expected: zero-extended
            "positive_immediate_small"
        );

        test_sign_extend(
            17'h07FFF,          // input: max positive (bit 16 = 0, all others 1)
            32'h00007FFF,       // expected: zero-extended
            "positive_immediate_max"
        );

        test_sign_extend(
            17'h05555,          // input: alternating pattern, bit 16 = 0
            32'h00005555,       // expected: zero-extended
            "positive_immediate_pattern"
        );

        // ------------------------------------------------------------
        // Test 2: Negative immediate (bit 16 = 1)
        // Upper 15 bits should be filled with 1s
        // ------------------------------------------------------------
        test_sign_extend(
            17'h10000,          // input: bit 16 set, rest zero
            32'hFFFF0000,       // expected: sign-extended
            "negative_immediate_bit16_only"
        );

        test_sign_extend(
            17'h10001,          // input: bit 16 set, LSB set
            32'hFFFF0001,       // expected: sign-extended
            "negative_immediate_small"
        );

        test_sign_extend(
            17'h1FFFF,          // input: all bits set (max negative magnitude)
            32'hFFFFFFFF,       // expected: all ones
            "negative_immediate_all_ones"
        );

        test_sign_extend(
            17'h15555,          // input: alternating pattern, bit 16 = 1
            32'hFFFF5555,       // expected: sign-extended
            "negative_immediate_pattern"
        );

        // ------------------------------------------------------------
        // Test 3: Zero immediate (special case of positive)
        // Already covered by positive_immediate_zero, but explicitly
        // called out per specification requirement.
        // ------------------------------------------------------------
        test_sign_extend(
            17'h00000,          // input: zero
            32'h00000000,       // expected: zero
            "zero_immediate"
        );

        // ------------------------------------------------------------
        // Test 4: Verify that stall does not corrupt the immediate
        // ------------------------------------------------------------
        begin
            logic [31:0] captured_val;

            // Drive a known value and let it propagate
            @(negedge clock);
            ID_SignExtImm = 17'h01234;
            ID_Stall      = 1'b0;
            EX_Stall      = 1'b0;
            ID_Flush      = 1'b0;
            @(posedge clock);
            #1;
            captured_val = EX_SignExtImm;
            if (captured_val !== 32'h00001234) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] stall_test: initial value mismatch, expected 0x00001234, got 0x%08x",
                       captured_val);
            end

            // Now assert EX_Stall and change input
            @(negedge clock);
            EX_Stall      = 1'b1;
            ID_SignExtImm = 17'h1ABCD;
            @(posedge clock);
            #1;
            // Output should remain unchanged due to stall
            if (EX_SignExtImm !== 32'h00001234) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] stall_test: value changed during EX_Stall, expected 0x00001234, got 0x%08x",
                       EX_SignExtImm);
            end

            // Release stall and check new value propagates
            @(negedge clock);
            EX_Stall = 1'b0;
            // ID_SignExtImm still holds 17'h1ABCD from above
            @(posedge clock);
            #1;
            if (EX_SignExtImm !== 32'hFFFFABCD) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] stall_test: value did not update after EX_Stall release, expected 0xFFFFABCD, got 0x%08x",
                       EX_SignExtImm);
            end
        end

        // ------------------------------------------------------------
        // Test 5: Verify that flush clears the immediate
        // ------------------------------------------------------------
        begin
            // Drive a known value and let it propagate
            @(negedge clock);
            ID_SignExtImm = 17'h05555;
            ID_Flush      = 1'b0;
            ID_Stall      = 1'b0;
            EX_Stall      = 1'b0;
            @(posedge clock);
            #1;
            if (EX_SignExtImm !== 32'h00005555) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] flush_test: initial value mismatch, expected 0x00005555, got 0x%08x",
                       EX_SignExtImm);
            end

            // Assert flush
            @(negedge clock);
            ID_Flush = 1'b1;
            @(posedge clock);
            #1;
            // After flush, output should be zero
            if (EX_SignExtImm !== 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] flush_test: value not cleared after flush, expected 0x00000000, got 0x%08x",
                       EX_SignExtImm);
            end

            // Deassert flush and check new value propagates
            @(negedge clock);
            ID_Flush      = 1'b0;
            ID_SignExtImm = 17'h1AAAA;
            @(posedge clock);
            #1;
            if (EX_SignExtImm !== 32'hFFFFAAAA) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] flush_test: value did not update after flush release, expected 0xFFFFAAAA, got 0x%08x",
                       EX_SignExtImm);
            end
        end

        // All tests passed
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end

endmodule

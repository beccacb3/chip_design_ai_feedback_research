// Testbench for REQ_SIGN_EXTEND_IMMEDIATE
// Verifies that the 17-bit sign-extended immediate value is correctly
// extended to 32 bits based on its sign bit (bit 16).

`timescale 1ns / 1ps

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

    // Instantiate DUT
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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to initialize all ID inputs to default inactive values
    task automatic init_id_inputs();
        ID_Flush         <= 1'b0;
        ID_Stall         <= 1'b0;
        EX_Stall         <= 1'b0;
        ID_Link          <= 1'b0;
        ID_RegDst        <= 1'b0;
        ID_ALUSrcImm     <= 1'b0;
        ID_ALUOp         <= 5'b0;
        ID_Movn          <= 1'b0;
        ID_Movz          <= 1'b0;
        ID_LLSC          <= 1'b0;
        ID_MemRead       <= 1'b0;
        ID_MemWrite      <= 1'b0;
        ID_MemByte       <= 1'b0;
        ID_MemHalf       <= 1'b0;
        ID_MemSignExtend <= 1'b0;
        ID_Left          <= 1'b0;
        ID_Right         <= 1'b0;
        ID_RegWrite      <= 1'b0;
        ID_MemtoReg      <= 1'b0;
        ID_ReverseEndian <= 1'b0;
        ID_Rs            <= 5'b0;
        ID_Rt            <= 5'b0;
        ID_WantRsByEX    <= 1'b0;
        ID_NeedRsByEX    <= 1'b0;
        ID_WantRtByEX    <= 1'b0;
        ID_NeedRtByEX    <= 1'b0;
        ID_KernelMode    <= 1'b0;
        ID_RestartPC     <= 32'b0;
        ID_IsBDS         <= 1'b0;
        ID_Trap          <= 1'b0;
        ID_TrapCond      <= 1'b0;
        ID_EX_CanErr     <= 1'b0;
        ID_M_CanErr      <= 1'b0;
        ID_ReadData1     <= 32'b0;
        ID_ReadData2     <= 32'b0;
        ID_SignExtImm    <= 17'b0;
    endtask

    // Task to drive a test vector and check EX_SignExtImm
    // Drives stimulus on negedge, waits one full cycle for DUT to sample
    // and propagate through combinational logic, then checks on next negedge.
    task automatic check_sign_extend(
        input [16:0] imm_in,
        input [31:0] expected
    );
        // Drive stimulus on negedge, well before next posedge sampling edge
        @(negedge clock);
        ID_SignExtImm <= imm_in;
        // Wait for posedge where DUT samples the input into its internal register
        @(posedge clock);
        // Wait for negedge to allow combinational logic to settle after register update
        @(negedge clock);
        // Check output after combinational propagation
        if (EX_SignExtImm !== expected) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Input=17'h%05h, Expected=32'h%08h, Got=32'h%08h",
                   imm_in, expected, EX_SignExtImm);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock and inputs
        clock = 1'b0;
        init_id_inputs();

        // Apply reset
        apply_reset();

        // After reset, wait one cycle then verify EX_SignExtImm is zero
        // The reset clears internal registers on posedge; output settles after.
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After reset, expected 32'h00000000, got 32'h%08h",
                   EX_SignExtImm);
        end

        // ------------------------------------------------------------
        // Scenario: positive_immediate
        // Bit 16 = 0, upper 15 bits should be filled with 0s
        // ------------------------------------------------------------
        check_sign_extend(17'h00000, 32'h00000000);  // zero (also covers zero_immediate)
        check_sign_extend(17'h00001, 32'h00000001);  // smallest positive
        check_sign_extend(17'h07FFF, 32'h00007FFF);  // largest positive (bit 16 = 0, all lower bits 1)
        check_sign_extend(17'h01234, 32'h00001234);  // arbitrary positive
        check_sign_extend(17'h05555, 32'h00005555);  // alternating pattern
        check_sign_extend(17'h02AAA, 32'h00002AAA);  // another pattern

        // ------------------------------------------------------------
        // Scenario: negative_immediate
        // Bit 16 = 1, upper 15 bits should be filled with 1s
        // ------------------------------------------------------------
        check_sign_extend(17'h10000, 32'hFFFF0000);  // smallest magnitude negative (bit 16=1, rest 0)
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF);  // all bits 1 (-1 in two's complement)
        check_sign_extend(17'h18000, 32'hFFFF8000);  // arbitrary negative
        check_sign_extend(17'h15555, 32'hFFFF5555);  // alternating pattern negative
        check_sign_extend(17'h12AAA, 32'hFFFF2AAA);  // another pattern negative
        check_sign_extend(17'h10001, 32'hFFFF0001);  // negative with LSB set

        // ------------------------------------------------------------
        // Scenario: zero_immediate
        // Already covered above with 17'h00000, but test explicitly
        // ------------------------------------------------------------
        check_sign_extend(17'h00000, 32'h00000000);

        // ------------------------------------------------------------
        // Corner case: EX_Stall holds previous value
        // ------------------------------------------------------------
        // First, drive a known value and let it propagate
        @(negedge clock);
        ID_SignExtImm <= 17'h01234;
        @(posedge clock);
        @(negedge clock);
        // Verify it propagated
        if (EX_SignExtImm !== 32'h00001234) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Before EX_Stall, expected 32'h00001234, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Now apply EX_Stall and change input
        EX_Stall      <= 1'b1;
        ID_SignExtImm <= 17'h1ABCD;
        @(posedge clock);
        @(negedge clock);
        // Output should still be the previous value (0x00001234) due to stall
        if (EX_SignExtImm !== 32'h00001234) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] During EX_Stall, expected 32'h00001234, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Release stall and check new value propagates
        EX_Stall      <= 1'b0;
        ID_SignExtImm <= 17'h1ABCD;
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'hFFFFABCD) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After EX_Stall release, expected 32'hFFFFABCD, got 32'h%08h",
                   EX_SignExtImm);
        end

        // ------------------------------------------------------------
        // Corner case: ID_Stall holds previous value
        // ------------------------------------------------------------
        // Drive a known value and let it propagate
        @(negedge clock);
        ID_SignExtImm <= 17'h05555;
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00005555) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Before ID_Stall, expected 32'h00005555, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Apply ID_Stall and change input
        ID_Stall      <= 1'b1;
        ID_SignExtImm <= 17'h1AAAA;
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00005555) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] During ID_Stall, expected 32'h00005555, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Release stall and check new value propagates
        ID_Stall      <= 1'b0;
        ID_SignExtImm <= 17'h1AAAA;
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'hFFFFAAAA) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After ID_Stall release, expected 32'hFFFFAAAA, got 32'h%08h",
                   EX_SignExtImm);
        end

        // ------------------------------------------------------------
        // Corner case: ID_Flush clears the output
        // ------------------------------------------------------------
        // Drive a known value and let it propagate
        @(negedge clock);
        ID_SignExtImm <= 17'h01234;
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00001234) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Before ID_Flush, expected 32'h00001234, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Apply ID_Flush and change input
        ID_Flush      <= 1'b1;
        ID_SignExtImm <= 17'h1FFFF;
        @(posedge clock);
        @(negedge clock);
        // After flush, output should be zero
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After ID_Flush, expected 32'h00000000, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Release flush and check new value propagates
        ID_Flush      <= 1'b0;
        ID_SignExtImm <= 17'h1FFFF;
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'hFFFFFFFF) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After ID_Flush release, expected 32'hFFFFFFFF, got 32'h%08h",
                   EX_SignExtImm);
        end

        // All checks passed
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end

endmodule

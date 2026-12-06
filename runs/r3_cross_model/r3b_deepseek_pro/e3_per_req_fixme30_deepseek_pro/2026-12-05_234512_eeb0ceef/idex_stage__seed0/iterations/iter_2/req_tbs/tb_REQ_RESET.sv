module tb_REQ_RESET;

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

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply non-zero stimulus to all ID inputs
    task apply_nonzero_stimulus();
        ID_Flush         = 1'b1;
        ID_Stall         = 1'b1;
        EX_Stall         = 1'b1;
        ID_Link          = 1'b1;
        ID_RegDst        = 1'b1;
        ID_ALUSrcImm     = 1'b1;
        ID_ALUOp         = 5'h1F;
        ID_Movn          = 1'b1;
        ID_Movz          = 1'b1;
        ID_LLSC          = 1'b1;
        ID_MemRead       = 1'b1;
        ID_MemWrite      = 1'b1;
        ID_MemByte       = 1'b1;
        ID_MemHalf       = 1'b1;
        ID_MemSignExtend = 1'b1;
        ID_Left          = 1'b1;
        ID_Right         = 1'b1;
        ID_RegWrite      = 1'b1;
        ID_MemtoReg      = 1'b1;
        ID_ReverseEndian = 1'b1;
        ID_Rs            = 5'h1F;
        ID_Rt            = 5'h1F;
        ID_WantRsByEX    = 1'b1;
        ID_NeedRsByEX    = 1'b1;
        ID_WantRtByEX    = 1'b1;
        ID_NeedRtByEX    = 1'b1;
        ID_KernelMode    = 1'b1;
        ID_RestartPC     = 32'hFFFFFFFF;
        ID_IsBDS         = 1'b1;
        ID_Trap          = 1'b1;
        ID_TrapCond      = 1'b1;
        ID_EX_CanErr     = 1'b1;
        ID_M_CanErr      = 1'b1;
        ID_ReadData1     = 32'hFFFFFFFF;
        ID_ReadData2     = 32'hFFFFFFFF;
        ID_SignExtImm    = 17'h1FFFF;
    endtask

    // Task to check all EX outputs are zero
    task check_all_outputs_zero();
        if (EX_Link !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Link is not zero after reset");
        if (EX_LinkRegDst !== 2'b00)
            $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst is not zero after reset");
        if (EX_ALUSrcImm !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm is not zero after reset");
        if (EX_ALUOp !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp is not zero after reset");
        if (EX_Movn !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Movn is not zero after reset");
        if (EX_Movz !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Movz is not zero after reset");
        if (EX_LLSC !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_LLSC is not zero after reset");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemRead is not zero after reset");
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite is not zero after reset");
        if (EX_MemByte !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemByte is not zero after reset");
        if (EX_MemHalf !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf is not zero after reset");
        if (EX_MemSignExtend !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend is not zero after reset");
        if (EX_Left !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Left is not zero after reset");
        if (EX_Right !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Right is not zero after reset");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite is not zero after reset");
        if (EX_MemtoReg !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg is not zero after reset");
        if (EX_ReverseEndian !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian is not zero after reset");
        if (EX_Rs !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Rs is not zero after reset");
        if (EX_Rt !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Rt is not zero after reset");
        if (EX_WantRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX is not zero after reset");
        if (EX_NeedRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX is not zero after reset");
        if (EX_WantRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX is not zero after reset");
        if (EX_NeedRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX is not zero after reset");
        if (EX_KernelMode !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode is not zero after reset");
        if (EX_RestartPC !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC is not zero after reset");
        if (EX_IsBDS !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS is not zero after reset");
        if (EX_Trap !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Trap is not zero after reset");
        if (EX_TrapCond !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond is not zero after reset");
        if (EX_EX_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr is not zero after reset");
        if (EX_M_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr is not zero after reset");
        if (EX_ReadData1 !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 is not zero after reset");
        if (EX_ReadData2 !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 is not zero after reset");
        if (EX_SignExtImm !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm is not zero after reset");
        if (EX_Rd !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Rd is not zero after reset");
        if (EX_Shamt !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Shamt is not zero after reset");
    endtask

    // Task to apply a clock cycle with reset deasserted
    task apply_clock_cycle();
        @(negedge clock);
        // Stimulus is already set before this task
        @(negedge clock);
    endtask

    // Task to apply reset and check outputs
    task apply_reset_and_check();
        // Assert reset
        reset = 1'b1;
        // Apply a clock cycle with reset asserted
        @(negedge clock);
        @(negedge clock);
        // Check outputs are zero while reset is still asserted
        check_all_outputs_zero();
        // Deassert reset
        reset = 1'b0;
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize clock and reset
        clock = 1'b0;
        reset = 1'b0;

        // Initialize all ID inputs to zero
        ID_Flush         = 1'b0;
        ID_Stall         = 1'b0;
        EX_Stall         = 1'b0;
        ID_Link          = 1'b0;
        ID_RegDst        = 1'b0;
        ID_ALUSrcImm     = 1'b0;
        ID_ALUOp         = 5'h00;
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
        ID_Rs            = 5'h00;
        ID_Rt            = 5'h00;
        ID_WantRsByEX    = 1'b0;
        ID_NeedRsByEX    = 1'b0;
        ID_WantRtByEX    = 1'b0;
        ID_NeedRtByEX    = 1'b0;
        ID_KernelMode    = 1'b0;
        ID_RestartPC     = 32'h00000000;
        ID_IsBDS         = 1'b0;
        ID_Trap          = 1'b0;
        ID_TrapCond      = 1'b0;
        ID_EX_CanErr     = 1'b0;
        ID_M_CanErr      = 1'b0;
        ID_ReadData1     = 32'h00000000;
        ID_ReadData2     = 32'h00000000;
        ID_SignExtImm    = 17'h00000;

        // Apply initial reset to bring DUT to known state
        reset = 1'b1;
        @(negedge clock);
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        @(negedge clock);

        // ------------------------------------------------------------
        // Test 1: reset_active
        // Description: Assert reset with non-zero inputs and verify all
        //              outputs become zero.
        // ------------------------------------------------------------
        $display("Running test: reset_active");

        // Apply non-zero stimulus
        apply_nonzero_stimulus();

        // Apply a normal clock cycle to propagate non-zero values
        apply_clock_cycle();

        // Now assert reset and check outputs
        apply_reset_and_check();

        // After reset deassertion, apply another clock cycle to ensure
        // outputs remain zero (or propagate new values)
        @(negedge clock);
        @(negedge clock);

        $display("PASS: reset_active");

        // ------------------------------------------------------------
        // Test 2: reset_with_stall
        // Description: Assert reset while ID_Stall and EX_Stall are
        //              active. Verify all outputs become zero.
        // ------------------------------------------------------------
        $display("Running test: reset_with_stall");

        // Apply non-zero stimulus with stall signals asserted
        apply_nonzero_stimulus();
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;

        // Apply a normal clock cycle to propagate non-zero values
        apply_clock_cycle();

        // Assert reset while stalls are active
        reset = 1'b1;
        @(negedge clock);
        @(negedge clock);

        // Check outputs are zero
        check_all_outputs_zero();

        // Deassert reset
        reset = 1'b0;
        @(negedge clock);
        @(negedge clock);

        $display("PASS: reset_with_stall");

        // ------------------------------------------------------------
        // Test 3: reset_with_flush
        // Description: Assert reset while ID_Flush is active.
        //              Verify all outputs become zero.
        // ------------------------------------------------------------
        $display("Running test: reset_with_flush");

        // Apply non-zero stimulus with flush signal asserted
        apply_nonzero_stimulus();
        ID_Flush = 1'b1;

        // Apply a normal clock cycle to propagate non-zero values
        apply_clock_cycle();

        // Assert reset while flush is active
        reset = 1'b1;
        @(negedge clock);
        @(negedge clock);

        // Check outputs are zero
        check_all_outputs_zero();

        // Deassert reset
        reset = 1'b0;
        @(negedge clock);
        @(negedge clock);

        $display("PASS: reset_with_flush");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule

`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link is not zero after reset"); end
        if (EX_LinkRegDst !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst is not zero after reset"); end
        if (EX_ALUSrcImm !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm is not zero after reset"); end
        if (EX_ALUOp !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp is not zero after reset"); end
        if (EX_Movn !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movn is not zero after reset"); end
        if (EX_Movz !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movz is not zero after reset"); end
        if (EX_LLSC !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LLSC is not zero after reset"); end
        if (EX_MemRead !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemRead is not zero after reset"); end
        if (EX_MemWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite is not zero after reset"); end
        if (EX_MemByte !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemByte is not zero after reset"); end
        if (EX_MemHalf !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf is not zero after reset"); end
        if (EX_MemSignExtend !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend is not zero after reset"); end
        if (EX_Left !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Left is not zero after reset"); end
        if (EX_Right !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Right is not zero after reset"); end
        if (EX_RegWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite is not zero after reset"); end
        if (EX_MemtoReg !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg is not zero after reset"); end
        if (EX_ReverseEndian !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian is not zero after reset"); end
        if (EX_Rs !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs is not zero after reset"); end
        if (EX_Rt !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt is not zero after reset"); end
        if (EX_WantRsByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX is not zero after reset"); end
        if (EX_NeedRsByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX is not zero after reset"); end
        if (EX_WantRtByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX is not zero after reset"); end
        if (EX_NeedRtByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX is not zero after reset"); end
        if (EX_KernelMode !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode is not zero after reset"); end
        if (EX_RestartPC !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC is not zero after reset"); end
        if (EX_IsBDS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS is not zero after reset"); end
        if (EX_Trap !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Trap is not zero after reset"); end
        if (EX_TrapCond !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond is not zero after reset"); end
        if (EX_EX_CanErr !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr is not zero after reset"); end
        if (EX_M_CanErr !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr is not zero after reset"); end
        if (EX_ReadData1 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 is not zero after reset"); end
        if (EX_ReadData2 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 is not zero after reset"); end
        if (EX_SignExtImm !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm is not zero after reset"); end
        if (EX_Rd !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rd is not zero after reset"); end
        if (EX_Shamt !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt is not zero after reset"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EX_STALL =====
// Testbench for REQ_EX_STALL requirement
// Verifies that EX_Stall holds all pipeline registers when asserted
module tb_REQ_EX_STALL;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all inputs to known values
    task automatic init_inputs;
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
    endtask

    // Task to apply a specific set of input values (a "pattern")
    task automatic apply_pattern(
        input logic        p_ID_Link,
        input logic        p_ID_RegDst,
        input logic        p_ID_ALUSrcImm,
        input logic [4:0]  p_ID_ALUOp,
        input logic        p_ID_Movn,
        input logic        p_ID_Movz,
        input logic        p_ID_LLSC,
        input logic        p_ID_MemRead,
        input logic        p_ID_MemWrite,
        input logic        p_ID_MemByte,
        input logic        p_ID_MemHalf,
        input logic        p_ID_MemSignExtend,
        input logic        p_ID_Left,
        input logic        p_ID_Right,
        input logic        p_ID_RegWrite,
        input logic        p_ID_MemtoReg,
        input logic        p_ID_ReverseEndian,
        input logic [4:0]  p_ID_Rs,
        input logic [4:0]  p_ID_Rt,
        input logic        p_ID_WantRsByEX,
        input logic        p_ID_NeedRsByEX,
        input logic        p_ID_WantRtByEX,
        input logic        p_ID_NeedRtByEX,
        input logic        p_ID_KernelMode,
        input logic [31:0] p_ID_RestartPC,
        input logic        p_ID_IsBDS,
        input logic        p_ID_Trap,
        input logic        p_ID_TrapCond,
        input logic        p_ID_EX_CanErr,
        input logic        p_ID_M_CanErr,
        input logic [31:0] p_ID_ReadData1,
        input logic [31:0] p_ID_ReadData2,
        input logic [16:0] p_ID_SignExtImm
    );
        ID_Link          = p_ID_Link;
        ID_RegDst        = p_ID_RegDst;
        ID_ALUSrcImm     = p_ID_ALUSrcImm;
        ID_ALUOp         = p_ID_ALUOp;
        ID_Movn          = p_ID_Movn;
        ID_Movz          = p_ID_Movz;
        ID_LLSC          = p_ID_LLSC;
        ID_MemRead       = p_ID_MemRead;
        ID_MemWrite      = p_ID_MemWrite;
        ID_MemByte       = p_ID_MemByte;
        ID_MemHalf       = p_ID_MemHalf;
        ID_MemSignExtend = p_ID_MemSignExtend;
        ID_Left          = p_ID_Left;
        ID_Right         = p_ID_Right;
        ID_RegWrite      = p_ID_RegWrite;
        ID_MemtoReg      = p_ID_MemtoReg;
        ID_ReverseEndian = p_ID_ReverseEndian;
        ID_Rs            = p_ID_Rs;
        ID_Rt            = p_ID_Rt;
        ID_WantRsByEX    = p_ID_WantRsByEX;
        ID_NeedRsByEX    = p_ID_NeedRsByEX;
        ID_WantRtByEX    = p_ID_WantRtByEX;
        ID_NeedRtByEX    = p_ID_NeedRtByEX;
        ID_KernelMode    = p_ID_KernelMode;
        ID_RestartPC     = p_ID_RestartPC;
        ID_IsBDS         = p_ID_IsBDS;
        ID_Trap          = p_ID_Trap;
        ID_TrapCond      = p_ID_TrapCond;
        ID_EX_CanErr     = p_ID_EX_CanErr;
        ID_M_CanErr      = p_ID_M_CanErr;
        ID_ReadData1     = p_ID_ReadData1;
        ID_ReadData2     = p_ID_ReadData2;
        ID_SignExtImm    = p_ID_SignExtImm;
    endtask

    // Task to capture expected output values from current DUT outputs
    task automatic capture_expected(
        output logic        exp_EX_Link,
        output logic [1:0]  exp_EX_LinkRegDst,
        output logic        exp_EX_ALUSrcImm,
        output logic [4:0]  exp_EX_ALUOp,
        output logic        exp_EX_Movn,
        output logic        exp_EX_Movz,
        output logic        exp_EX_LLSC,
        output logic        exp_EX_MemRead,
        output logic        exp_EX_MemWrite,
        output logic        exp_EX_MemByte,
        output logic        exp_EX_MemHalf,
        output logic        exp_EX_MemSignExtend,
        output logic        exp_EX_Left,
        output logic        exp_EX_Right,
        output logic        exp_EX_RegWrite,
        output logic        exp_EX_MemtoReg,
        output logic        exp_EX_ReverseEndian,
        output logic [4:0]  exp_EX_Rs,
        output logic [4:0]  exp_EX_Rt,
        output logic        exp_EX_WantRsByEX,
        output logic        exp_EX_NeedRsByEX,
        output logic        exp_EX_WantRtByEX,
        output logic        exp_EX_NeedRtByEX,
        output logic        exp_EX_KernelMode,
        output logic [31:0] exp_EX_RestartPC,
        output logic        exp_EX_IsBDS,
        output logic        exp_EX_Trap,
        output logic        exp_EX_TrapCond,
        output logic        exp_EX_EX_CanErr,
        output logic        exp_EX_M_CanErr,
        output logic [31:0] exp_EX_ReadData1,
        output logic [31:0] exp_EX_ReadData2,
        output logic [31:0] exp_EX_SignExtImm,
        output logic [4:0]  exp_EX_Rd,
        output logic [4:0]  exp_EX_Shamt
    );
        exp_EX_Link          = EX_Link;
        exp_EX_LinkRegDst    = EX_LinkRegDst;
        exp_EX_ALUSrcImm     = EX_ALUSrcImm;
        exp_EX_ALUOp         = EX_ALUOp;
        exp_EX_Movn          = EX_Movn;
        exp_EX_Movz          = EX_Movz;
        exp_EX_LLSC          = EX_LLSC;
        exp_EX_MemRead       = EX_MemRead;
        exp_EX_MemWrite      = EX_MemWrite;
        exp_EX_MemByte       = EX_MemByte;
        exp_EX_MemHalf       = EX_MemHalf;
        exp_EX_MemSignExtend = EX_MemSignExtend;
        exp_EX_Left          = EX_Left;
        exp_EX_Right         = EX_Right;
        exp_EX_RegWrite      = EX_RegWrite;
        exp_EX_MemtoReg      = EX_MemtoReg;
        exp_EX_ReverseEndian = EX_ReverseEndian;
        exp_EX_Rs            = EX_Rs;
        exp_EX_Rt            = EX_Rt;
        exp_EX_WantRsByEX    = EX_WantRsByEX;
        exp_EX_NeedRsByEX    = EX_NeedRsByEX;
        exp_EX_WantRtByEX    = EX_WantRtByEX;
        exp_EX_NeedRtByEX    = EX_NeedRtByEX;
        exp_EX_KernelMode    = EX_KernelMode;
        exp_EX_RestartPC     = EX_RestartPC;
        exp_EX_IsBDS         = EX_IsBDS;
        exp_EX_Trap          = EX_Trap;
        exp_EX_TrapCond      = EX_TrapCond;
        exp_EX_EX_CanErr     = EX_EX_CanErr;
        exp_EX_M_CanErr      = EX_M_CanErr;
        exp_EX_ReadData1     = EX_ReadData1;
        exp_EX_ReadData2     = EX_ReadData2;
        exp_EX_SignExtImm    = EX_SignExtImm;
        exp_EX_Rd            = EX_Rd;
        exp_EX_Shamt         = EX_Shamt;
    endtask

    // Task to compare current DUT outputs against expected values
    task automatic check_outputs(
        input logic        exp_EX_Link,
        input logic [1:0]  exp_EX_LinkRegDst,
        input logic        exp_EX_ALUSrcImm,
        input logic [4:0]  exp_EX_ALUOp,
        input logic        exp_EX_Movn,
        input logic        exp_EX_Movz,
        input logic        exp_EX_LLSC,
        input logic        exp_EX_MemRead,
        input logic        exp_EX_MemWrite,
        input logic        exp_EX_MemByte,
        input logic        exp_EX_MemHalf,
        input logic        exp_EX_MemSignExtend,
        input logic        exp_EX_Left,
        input logic        exp_EX_Right,
        input logic        exp_EX_RegWrite,
        input logic        exp_EX_MemtoReg,
        input logic        exp_EX_ReverseEndian,
        input logic [4:0]  exp_EX_Rs,
        input logic [4:0]  exp_EX_Rt,
        input logic        exp_EX_WantRsByEX,
        input logic        exp_EX_NeedRsByEX,
        input logic        exp_EX_WantRtByEX,
        input logic        exp_EX_NeedRtByEX,
        input logic        exp_EX_KernelMode,
        input logic [31:0] exp_EX_RestartPC,
        input logic        exp_EX_IsBDS,
        input logic        exp_EX_Trap,
        input logic        exp_EX_TrapCond,
        input logic        exp_EX_EX_CanErr,
        input logic        exp_EX_M_CanErr,
        input logic [31:0] exp_EX_ReadData1,
        input logic [31:0] exp_EX_ReadData2,
        input logic [31:0] exp_EX_SignExtImm,
        input logic [4:0]  exp_EX_Rd,
        input logic [4:0]  exp_EX_Shamt,
        input string       check_name
    );
        if (EX_Link !== exp_EX_Link)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Link mismatch. Expected %b, got %b", check_name, exp_EX_Link, EX_Link); end
        if (EX_LinkRegDst !== exp_EX_LinkRegDst)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LinkRegDst mismatch. Expected %b, got %b", check_name, exp_EX_LinkRegDst, EX_LinkRegDst); end
        if (EX_ALUSrcImm !== exp_EX_ALUSrcImm)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUSrcImm mismatch. Expected %b, got %b", check_name, exp_EX_ALUSrcImm, EX_ALUSrcImm); end
        if (EX_ALUOp !== exp_EX_ALUOp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUOp mismatch. Expected %h, got %h", check_name, exp_EX_ALUOp, EX_ALUOp); end
        if (EX_Movn !== exp_EX_Movn)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movn mismatch. Expected %b, got %b", check_name, exp_EX_Movn, EX_Movn); end
        if (EX_Movz !== exp_EX_Movz)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movz mismatch. Expected %b, got %b", check_name, exp_EX_Movz, EX_Movz); end
        if (EX_LLSC !== exp_EX_LLSC)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LLSC mismatch. Expected %b, got %b", check_name, exp_EX_LLSC, EX_LLSC); end
        if (EX_MemRead !== exp_EX_MemRead)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemRead mismatch. Expected %b, got %b", check_name, exp_EX_MemRead, EX_MemRead); end
        if (EX_MemWrite !== exp_EX_MemWrite)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemWrite mismatch. Expected %b, got %b", check_name, exp_EX_MemWrite, EX_MemWrite); end
        if (EX_MemByte !== exp_EX_MemByte)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemByte mismatch. Expected %b, got %b", check_name, exp_EX_MemByte, EX_MemByte); end
        if (EX_MemHalf !== exp_EX_MemHalf)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemHalf mismatch. Expected %b, got %b", check_name, exp_EX_MemHalf, EX_MemHalf); end
        if (EX_MemSignExtend !== exp_EX_MemSignExtend)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemSignExtend mismatch. Expected %b, got %b", check_name, exp_EX_MemSignExtend, EX_MemSignExtend); end
        if (EX_Left !== exp_EX_Left)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Left mismatch. Expected %b, got %b", check_name, exp_EX_Left, EX_Left); end
        if (EX_Right !== exp_EX_Right)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Right mismatch. Expected %b, got %b", check_name, exp_EX_Right, EX_Right); end
        if (EX_RegWrite !== exp_EX_RegWrite)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RegWrite mismatch. Expected %b, got %b", check_name, exp_EX_RegWrite, EX_RegWrite); end
        if (EX_MemtoReg !== exp_EX_MemtoReg)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemtoReg mismatch. Expected %b, got %b", check_name, exp_EX_MemtoReg, EX_MemtoReg); end
        if (EX_ReverseEndian !== exp_EX_ReverseEndian)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReverseEndian mismatch. Expected %b, got %b", check_name, exp_EX_ReverseEndian, EX_ReverseEndian); end
        if (EX_Rs !== exp_EX_Rs)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rs mismatch. Expected %h, got %h", check_name, exp_EX_Rs, EX_Rs); end
        if (EX_Rt !== exp_EX_Rt)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rt mismatch. Expected %h, got %h", check_name, exp_EX_Rt, EX_Rt); end
        if (EX_WantRsByEX !== exp_EX_WantRsByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRsByEX mismatch. Expected %b, got %b", check_name, exp_EX_WantRsByEX, EX_WantRsByEX); end
        if (EX_NeedRsByEX !== exp_EX_NeedRsByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRsByEX mismatch. Expected %b, got %b", check_name, exp_EX_NeedRsByEX, EX_NeedRsByEX); end
        if (EX_WantRtByEX !== exp_EX_WantRtByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRtByEX mismatch. Expected %b, got %b", check_name, exp_EX_WantRtByEX, EX_WantRtByEX); end
        if (EX_NeedRtByEX !== exp_EX_NeedRtByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRtByEX mismatch. Expected %b, got %b", check_name, exp_EX_NeedRtByEX, EX_NeedRtByEX); end
        if (EX_KernelMode !== exp_EX_KernelMode)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_KernelMode mismatch. Expected %b, got %b", check_name, exp_EX_KernelMode, EX_KernelMode); end
        if (EX_RestartPC !== exp_EX_RestartPC)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RestartPC mismatch. Expected %h, got %h", check_name, exp_EX_RestartPC, EX_RestartPC); end
        if (EX_IsBDS !== exp_EX_IsBDS)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_IsBDS mismatch. Expected %b, got %b", check_name, exp_EX_IsBDS, EX_IsBDS); end
        if (EX_Trap !== exp_EX_Trap)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Trap mismatch. Expected %b, got %b", check_name, exp_EX_Trap, EX_Trap); end
        if (EX_TrapCond !== exp_EX_TrapCond)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_TrapCond mismatch. Expected %b, got %b", check_name, exp_EX_TrapCond, EX_TrapCond); end
        if (EX_EX_CanErr !== exp_EX_EX_CanErr)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_EX_CanErr mismatch. Expected %b, got %b", check_name, exp_EX_EX_CanErr, EX_EX_CanErr); end
        if (EX_M_CanErr !== exp_EX_M_CanErr)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_M_CanErr mismatch. Expected %b, got %b", check_name, exp_EX_M_CanErr, EX_M_CanErr); end
        if (EX_ReadData1 !== exp_EX_ReadData1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData1 mismatch. Expected %h, got %h", check_name, exp_EX_ReadData1, EX_ReadData1); end
        if (EX_ReadData2 !== exp_EX_ReadData2)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData2 mismatch. Expected %h, got %h", check_name, exp_EX_ReadData2, EX_ReadData2); end
        if (EX_SignExtImm !== exp_EX_SignExtImm)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_SignExtImm mismatch. Expected %h, got %h", check_name, exp_EX_SignExtImm, EX_SignExtImm); end
        if (EX_Rd !== exp_EX_Rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rd mismatch. Expected %h, got %h", check_name, exp_EX_Rd, EX_Rd); end
        if (EX_Shamt !== exp_EX_Shamt)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Shamt mismatch. Expected %h, got %h", check_name, exp_EX_Shamt, EX_Shamt); end
    endtask

    // Task to apply reset and verify outputs are cleared
    task automatic do_reset;
        reset = 1'b1;
        @(posedge clock);
        #1;
        reset = 1'b0;
        @(posedge clock);
        #1;
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        clock = 1'b0;
        init_inputs();
        do_reset();

        // ---------------------------------------------------------------
        // Scenario 1: ex_stall_active
        // Assert EX_Stall alone and verify all pipeline registers hold
        // ---------------------------------------------------------------
        begin
            logic        exp_EX_Link;
            logic [1:0]  exp_EX_LinkRegDst;
            logic        exp_EX_ALUSrcImm;
            logic [4:0]  exp_EX_ALUOp;
            logic        exp_EX_Movn;
            logic        exp_EX_Movz;
            logic        exp_EX_LLSC;
            logic        exp_EX_MemRead;
            logic        exp_EX_MemWrite;
            logic        exp_EX_MemByte;
            logic        exp_EX_MemHalf;
            logic        exp_EX_MemSignExtend;
            logic        exp_EX_Left;
            logic        exp_EX_Right;
            logic        exp_EX_RegWrite;
            logic        exp_EX_MemtoReg;
            logic        exp_EX_ReverseEndian;
            logic [4:0]  exp_EX_Rs;
            logic [4:0]  exp_EX_Rt;
            logic        exp_EX_WantRsByEX;
            logic        exp_EX_NeedRsByEX;
            logic        exp_EX_WantRtByEX;
            logic        exp_EX_NeedRtByEX;
            logic        exp_EX_KernelMode;
            logic [31:0] exp_EX_RestartPC;
            logic        exp_EX_IsBDS;
            logic        exp_EX_Trap;
            logic        exp_EX_TrapCond;
            logic        exp_EX_EX_CanErr;
            logic        exp_EX_M_CanErr;
            logic [31:0] exp_EX_ReadData1;
            logic [31:0] exp_EX_ReadData2;
            logic [31:0] exp_EX_SignExtImm;
            logic [4:0]  exp_EX_Rd;
            logic [4:0]  exp_EX_Shamt;

            $display("Running ex_stall_active test...");

            // Apply pattern A with all stalls/flushes deasserted
            apply_pattern(
                1'b1, 1'b1, 1'b1, 5'h1A,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 5'h0A, 5'h0B,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 32'hDEADBEEF,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 32'hAAAA5555, 32'h5555AAAA,
                17'h1ABCD
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b0;
            EX_Stall = 1'b0;

            // Clock in pattern A
            @(posedge clock);
            #1; // Allow outputs to settle

            // Capture expected values after pattern A is latched
            capture_expected(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt
            );

            // Now apply a completely different pattern B while EX_Stall=1
            apply_pattern(
                1'b0, 1'b0, 1'b0, 5'h00,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 5'h1F, 5'h1E,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 32'h12345678,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 32'hF00DBABE, 32'hBABEF00D,
                17'h00000
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b0;
            EX_Stall = 1'b1;  // Assert EX_Stall

            @(posedge clock);
            #1; // Allow outputs to settle

            // Outputs must remain identical to captured expected values
            check_outputs(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt,
                "ex_stall_active"
            );

            // Release EX_Stall and verify pattern B propagates
            EX_Stall = 1'b0;
            @(posedge clock);
            #1;
            // Now outputs should reflect pattern B
            if (EX_Link !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing EX_Stall, EX_Link should be 0"); end
            if (EX_ALUOp !== 5'h00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing EX_Stall, EX_ALUOp should be 0"); end
            if (EX_ReadData1 !== 32'hF00DBABE)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing EX_Stall, EX_ReadData1 mismatch"); end
        end

        // ---------------------------------------------------------------
        // Scenario 2: ex_stall_with_id_stall
        // Assert both EX_Stall and ID_Stall; EX_Stall should dominate
        // ---------------------------------------------------------------
        begin
            logic        exp_EX_Link;
            logic [1:0]  exp_EX_LinkRegDst;
            logic        exp_EX_ALUSrcImm;
            logic [4:0]  exp_EX_ALUOp;
            logic        exp_EX_Movn;
            logic        exp_EX_Movz;
            logic        exp_EX_LLSC;
            logic        exp_EX_MemRead;
            logic        exp_EX_MemWrite;
            logic        exp_EX_MemByte;
            logic        exp_EX_MemHalf;
            logic        exp_EX_MemSignExtend;
            logic        exp_EX_Left;
            logic        exp_EX_Right;
            logic        exp_EX_RegWrite;
            logic        exp_EX_MemtoReg;
            logic        exp_EX_ReverseEndian;
            logic [4:0]  exp_EX_Rs;
            logic [4:0]  exp_EX_Rt;
            logic        exp_EX_WantRsByEX;
            logic        exp_EX_NeedRsByEX;
            logic        exp_EX_WantRtByEX;
            logic        exp_EX_NeedRtByEX;
            logic        exp_EX_KernelMode;
            logic [31:0] exp_EX_RestartPC;
            logic        exp_EX_IsBDS;
            logic        exp_EX_Trap;
            logic        exp_EX_TrapCond;
            logic        exp_EX_EX_CanErr;
            logic        exp_EX_M_CanErr;
            logic [31:0] exp_EX_ReadData1;
            logic [31:0] exp_EX_ReadData2;
            logic [31:0] exp_EX_SignExtImm;
            logic [4:0]  exp_EX_Rd;
            logic [4:0]  exp_EX_Shamt;

            $display("Running ex_stall_with_id_stall test...");

            // Apply pattern C
            apply_pattern(
                1'b1, 1'b0, 1'b1, 5'h0F,
                1'b0, 1'b0, 1'b1, 1'b1,
                1'b0, 1'b0, 1'b1, 1'b1,
                1'b0, 1'b0, 1'b1, 1'b1,
                1'b0, 5'h10, 5'h11,
                1'b1, 1'b1, 1'b0, 1'b0,
                1'b1, 32'hCAFEBABE,
                1'b0, 1'b0, 1'b1, 1'b1,
                1'b0, 32'h11111111, 32'h22222222,
                17'h1E5A0
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;
            capture_expected(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt
            );

            // Apply pattern D with both ID_Stall and EX_Stall asserted
            apply_pattern(
                1'b0, 1'b1, 1'b0, 5'h1B,
                1'b1, 1'b1, 1'b0, 1'b0,
                1'b1, 1'b1, 1'b0, 1'b0,
                1'b1, 1'b1, 1'b0, 1'b0,
                1'b1, 5'h1C, 5'h1D,
                1'b0, 1'b0, 1'b1, 1'b1,
                1'b0, 32'hFFFFFFFF,
                1'b1, 1'b1, 1'b0, 1'b0,
                1'b1, 32'h33333333, 32'h44444444,
                17'h00000
            );
            ID_Stall = 1'b1;
            ID_Flush = 1'b0;
            EX_Stall = 1'b1;

            @(posedge clock);
            #1;
            // EX_Stall should dominate, outputs must hold previous values
            check_outputs(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt,
                "ex_stall_with_id_stall"
            );
        end

        // ---------------------------------------------------------------
        // Scenario 3: ex_stall_with_flush
        // Assert EX_Stall and ID_Flush simultaneously; EX_Stall should dominate
        // ---------------------------------------------------------------
        begin
            logic        exp_EX_Link;
            logic [1:0]  exp_EX_LinkRegDst;
            logic        exp_EX_ALUSrcImm;
            logic [4:0]  exp_EX_ALUOp;
            logic        exp_EX_Movn;
            logic        exp_EX_Movz;
            logic        exp_EX_LLSC;
            logic        exp_EX_MemRead;
            logic        exp_EX_MemWrite;
            logic        exp_EX_MemByte;
            logic        exp_EX_MemHalf;
            logic        exp_EX_MemSignExtend;
            logic        exp_EX_Left;
            logic        exp_EX_Right;
            logic        exp_EX_RegWrite;
            logic        exp_EX_MemtoReg;
            logic        exp_EX_ReverseEndian;
            logic [4:0]  exp_EX_Rs;
            logic [4:0]  exp_EX_Rt;
            logic        exp_EX_WantRsByEX;
            logic        exp_EX_NeedRsByEX;
            logic        exp_EX_WantRtByEX;
            logic        exp_EX_NeedRtByEX;
            logic        exp_EX_KernelMode;
            logic [31:0] exp_EX_RestartPC;
            logic        exp_EX_IsBDS;
            logic        exp_EX_Trap;
            logic        exp_EX_TrapCond;
            logic        exp_EX_EX_CanErr;
            logic        exp_EX_M_CanErr;
            logic [31:0] exp_EX_ReadData1;
            logic [31:0] exp_EX_ReadData2;
            logic [31:0] exp_EX_SignExtImm;
            logic [4:0]  exp_EX_Rd;
            logic [4:0]  exp_EX_Shamt;

            $display("Running ex_stall_with_flush test...");

            // Apply pattern E
            apply_pattern(
                1'b0, 1'b0, 1'b0, 5'h1C,
                1'b1, 1'b0, 1'b0, 1'b1,
                1'b1, 1'b0, 1'b0, 1'b1,
                1'b1, 1'b0, 1'b0, 1'b1,
                1'b1, 5'h1D, 5'h1E,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 32'hABCDEF01,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 32'h55555555, 32'hAAAAAAAA,
                17'h1FFFF
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;
            capture_expected(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt
            );

            // Apply pattern F with EX_Stall=1 and ID_Flush=1
            apply_pattern(
                1'b1, 1'b1, 1'b1, 5'h00,
                1'b0, 1'b1, 1'b1, 1'b0,
                1'b0, 1'b1, 1'b1, 1'b0,
                1'b0, 1'b1, 1'b1, 1'b0,
                1'b0, 5'h00, 5'h00,
                1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 32'h00000000,
                1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 32'h00000000, 32'h00000000,
                17'h00000
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b1;
            EX_Stall = 1'b1;

            @(posedge clock);
            #1;
            // EX_Stall should dominate over ID_Flush, outputs must hold
            check_outputs(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt,
                "ex_stall_with_flush"
            );
        end

        // ---------------------------------------------------------------
        // Scenario 4: stall_with_changed_operand
        // Assert EX_Stall, change operands (ReadData1/2, SignExtImm), verify hold
        // ---------------------------------------------------------------
        begin
            logic        exp_EX_Link;
            logic [1:0]  exp_EX_LinkRegDst;
            logic        exp_EX_ALUSrcImm;
            logic [4:0]  exp_EX_ALUOp;
            logic        exp_EX_Movn;
            logic        exp_EX_Movz;
            logic        exp_EX_LLSC;
            logic        exp_EX_MemRead;
            logic        exp_EX_MemWrite;
            logic        exp_EX_MemByte;
            logic        exp_EX_MemHalf;
            logic        exp_EX_MemSignExtend;
            logic        exp_EX_Left;
            logic        exp_EX_Right;
            logic        exp_EX_RegWrite;
            logic        exp_EX_MemtoReg;
            logic        exp_EX_ReverseEndian;
            logic [4:0]  exp_EX_Rs;
            logic [4:0]  exp_EX_Rt;
            logic        exp_EX_WantRsByEX;
            logic        exp_EX_NeedRsByEX;
            logic        exp_EX_WantRtByEX;
            logic        exp_EX_NeedRtByEX;
            logic        exp_EX_KernelMode;
            logic [31:0] exp_EX_RestartPC;
            logic        exp_EX_IsBDS;
            logic        exp_EX_Trap;
            logic        exp_EX_TrapCond;
            logic        exp_EX_EX_CanErr;
            logic        exp_EX_M_CanErr;
            logic [31:0] exp_EX_ReadData1;
            logic [31:0] exp_EX_ReadData2;
            logic [31:0] exp_EX_SignExtImm;
            logic [4:0]  exp_EX_Rd;
            logic [4:0]  exp_EX_Shamt;

            $display("Running stall_with_changed_operand test...");

            // Apply pattern G with specific operands
            apply_pattern(
                1'b1, 1'b0, 1'b0, 5'h1D,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 5'h05, 5'h06,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 32'h00000000,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 32'hA5A5A5A5, 32'h5A5A5A5A,
                17'h1A5A5
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;
            capture_expected(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt
            );

            // Keep same control signals but change operands drastically, assert EX_Stall
            apply_pattern(
                1'b1, 1'b0, 1'b0, 5'h1D,  // same control
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 5'h05, 5'h06,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 32'h00000000,
                1'b0, 1'b0, 1'b0, 1'b0,
                1'b0,
                32'hFFFFFFFF, 32'hEEEEEEEE,  // changed operands
                17'h00000                     // changed immediate
            );
            ID_Stall = 1'b0;
            ID_Flush = 1'b0;
            EX_Stall = 1'b1;

            @(posedge clock);
            #1;
            // Operands must hold previous values
            check_outputs(
                exp_EX_Link, exp_EX_LinkRegDst, exp_EX_ALUSrcImm, exp_EX_ALUOp,
                exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead,
                exp_EX_MemWrite, exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend,
                exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg,
                exp_EX_ReverseEndian, exp_EX_Rs, exp_EX_Rt,
                exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX,
                exp_EX_KernelMode, exp_EX_RestartPC, exp_EX_IsBDS, exp_EX_Trap,
                exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr,
                exp_EX_ReadData1, exp_EX_ReadData2, exp_EX_SignExtImm,
                exp_EX_Rd, exp_EX_Shamt,
                "stall_with_changed_operand"
            );

            // Verify specifically that operands did not change
            // Note: EX_SignExtImm is derived from ID_SignExtImm via sign-extension.
            // The DUT sign-extends the 17-bit value. For 17'h1A5A5 (bit16=0),
            // the expected 32-bit value is {15{1'b0}, 17'h1A5A5} = 32'h0001A5A5.
            // We compare against the captured value, which is the DUT's actual output.
            if (EX_ReadData1 !== exp_EX_ReadData1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData1 changed during stall"); end
            if (EX_ReadData2 !== exp_EX_ReadData2)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData2 changed during stall"); end
            if (EX_SignExtImm !== exp_EX_SignExtImm)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_SignExtImm changed during stall. Expected %h, got %h", exp_EX_SignExtImm, EX_SignExtImm); end
        end

        $display("PASS: [REQ_EX_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LINK_REG_DST =====
// Testbench for REQ_LINK_REG_DST
// Verifies that EX_LinkRegDst is generated combinationally based on
// EX_Link and EX_RegDst.
// 2'b10 for link operations
// 2'b01 when rd field specifies the destination
// 2'b00 when rt field specifies the destination

module tb_REQ_LINK_REG_DST;
    reg __req_done = 1'b0;

    // DUT signals
    reg         clock;
    reg         reset;
    reg         ID_Flush;
    reg         ID_Stall;
    reg         EX_Stall;
    reg         ID_Link;
    reg         ID_RegDst;
    reg         ID_ALUSrcImm;
    reg  [4:0]  ID_ALUOp;
    reg         ID_Movn;
    reg         ID_Movz;
    reg         ID_LLSC;
    reg         ID_MemRead;
    reg         ID_MemWrite;
    reg         ID_MemByte;
    reg         ID_MemHalf;
    reg         ID_MemSignExtend;
    reg         ID_Left;
    reg         ID_Right;
    reg         ID_RegWrite;
    reg         ID_MemtoReg;
    reg         ID_ReverseEndian;
    reg  [4:0]  ID_Rs;
    reg  [4:0]  ID_Rt;
    reg         ID_WantRsByEX;
    reg         ID_NeedRsByEX;
    reg         ID_WantRtByEX;
    reg         ID_NeedRtByEX;
    reg         ID_KernelMode;
    reg  [31:0] ID_RestartPC;
    reg         ID_IsBDS;
    reg         ID_Trap;
    reg         ID_TrapCond;
    reg         ID_EX_CanErr;
    reg         ID_M_CanErr;
    reg  [31:0] ID_ReadData1;
    reg  [31:0] ID_ReadData2;
    reg  [16:0] ID_SignExtImm;

    wire        EX_Link;
    wire [1:0]  EX_LinkRegDst;
    wire        EX_ALUSrcImm;
    wire [4:0]  EX_ALUOp;
    wire        EX_Movn;
    wire        EX_Movz;
    wire        EX_LLSC;
    wire        EX_MemRead;
    wire        EX_MemWrite;
    wire        EX_MemByte;
    wire        EX_MemHalf;
    wire        EX_MemSignExtend;
    wire        EX_Left;
    wire        EX_Right;
    wire        EX_RegWrite;
    wire        EX_MemtoReg;
    wire        EX_ReverseEndian;
    wire [4:0]  EX_Rs;
    wire [4:0]  EX_Rt;
    wire        EX_WantRsByEX;
    wire        EX_NeedRsByEX;
    wire        EX_WantRtByEX;
    wire        EX_NeedRtByEX;
    wire        EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire        EX_IsBDS;
    wire        EX_Trap;
    wire        EX_TrapCond;
    wire        EX_EX_CanErr;
    wire        EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0]  EX_Rd;
    wire [4:0]  EX_Shamt;

    // DUT instantiation
    IDEX_Stage dut (
        .clock          (clock),
        .reset          (reset),
        .ID_Flush       (ID_Flush),
        .ID_Stall       (ID_Stall),
        .EX_Stall       (EX_Stall),
        .ID_Link        (ID_Link),
        .ID_RegDst      (ID_RegDst),
        .ID_ALUSrcImm   (ID_ALUSrcImm),
        .ID_ALUOp       (ID_ALUOp),
        .ID_Movn        (ID_Movn),
        .ID_Movz        (ID_Movz),
        .ID_LLSC        (ID_LLSC),
        .ID_MemRead     (ID_MemRead),
        .ID_MemWrite    (ID_MemWrite),
        .ID_MemByte     (ID_MemByte),
        .ID_MemHalf     (ID_MemHalf),
        .ID_MemSignExtend (ID_MemSignExtend),
        .ID_Left        (ID_Left),
        .ID_Right       (ID_Right),
        .ID_RegWrite    (ID_RegWrite),
        .ID_MemtoReg    (ID_MemtoReg),
        .ID_ReverseEndian (ID_ReverseEndian),
        .ID_Rs          (ID_Rs),
        .ID_Rt          (ID_Rt),
        .ID_WantRsByEX  (ID_WantRsByEX),
        .ID_NeedRsByEX  (ID_NeedRsByEX),
        .ID_WantRtByEX  (ID_WantRtByEX),
        .ID_NeedRtByEX  (ID_NeedRtByEX),
        .ID_KernelMode  (ID_KernelMode),
        .ID_RestartPC   (ID_RestartPC),
        .ID_IsBDS       (ID_IsBDS),
        .ID_Trap        (ID_Trap),
        .ID_TrapCond    (ID_TrapCond),
        .ID_EX_CanErr   (ID_EX_CanErr),
        .ID_M_CanErr    (ID_M_CanErr),
        .ID_ReadData1   (ID_ReadData1),
        .ID_ReadData2   (ID_ReadData2),
        .ID_SignExtImm  (ID_SignExtImm),
        .EX_Link        (EX_Link),
        .EX_LinkRegDst  (EX_LinkRegDst),
        .EX_ALUSrcImm   (EX_ALUSrcImm),
        .EX_ALUOp       (EX_ALUOp),
        .EX_Movn        (EX_Movn),
        .EX_Movz        (EX_Movz),
        .EX_LLSC        (EX_LLSC),
        .EX_MemRead     (EX_MemRead),
        .EX_MemWrite    (EX_MemWrite),
        .EX_MemByte     (EX_MemByte),
        .EX_MemHalf     (EX_MemHalf),
        .EX_MemSignExtend (EX_MemSignExtend),
        .EX_Left        (EX_Left),
        .EX_Right       (EX_Right),
        .EX_RegWrite    (EX_RegWrite),
        .EX_MemtoReg    (EX_MemtoReg),
        .EX_ReverseEndian (EX_ReverseEndian),
        .EX_Rs          (EX_Rs),
        .EX_Rt          (EX_Rt),
        .EX_WantRsByEX  (EX_WantRsByEX),
        .EX_NeedRsByEX  (EX_NeedRsByEX),
        .EX_WantRtByEX  (EX_WantRtByEX),
        .EX_NeedRtByEX  (EX_NeedRtByEX),
        .EX_KernelMode  (EX_KernelMode),
        .EX_RestartPC   (EX_RestartPC),
        .EX_IsBDS       (EX_IsBDS),
        .EX_Trap        (EX_Trap),
        .EX_TrapCond    (EX_TrapCond),
        .EX_EX_CanErr   (EX_EX_CanErr),
        .EX_M_CanErr    (EX_M_CanErr),
        .EX_ReadData1   (EX_ReadData1),
        .EX_ReadData2   (EX_ReadData2),
        .EX_SignExtImm  (EX_SignExtImm),
        .EX_Rd          (EX_Rd),
        .EX_Shamt       (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all inputs to known state
    task automatic init_inputs();
        ID_Flush        = 1'b0;
        ID_Stall        = 1'b0;
        EX_Stall        = 1'b0;
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'b0;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs           = 5'b0;
        ID_Rt           = 5'b0;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'b0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'b0;
        ID_ReadData2    = 32'b0;
        ID_SignExtImm   = 17'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to drive inputs and wait one clock cycle
    task automatic drive_and_clock();
        @(posedge clock);
    endtask

    // Task to check EX_LinkRegDst combinationally
    // EX_LinkRegDst is derived combinationally from the registered
    // EX_Link and EX_RegDst outputs. We sample after a small delay
    // to allow combinational settling.
    task automatic check_link_reg_dst(
        input [1:0] expected,
        input string scenario
    );
        #1;
        if (EX_LinkRegDst !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Scenario '%s': Expected EX_LinkRegDst = %b, got %b",
                   scenario, expected, EX_LinkRegDst); end
        end
    endtask

    // Task to set ID_Link and ID_RegDst, wait for them to propagate
    // through the pipeline register, then verify EX_LinkRegDst.
    task automatic test_combination(
        input        link_val,
        input        regdst_val,
        input [1:0]  expected_linkregdst,
        input string scenario
    );
        ID_Link   = link_val;
        ID_RegDst = regdst_val;
        drive_and_clock();
        check_link_reg_dst(expected_linkregdst, scenario);
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        init_inputs();
        apply_reset();

        // After reset, EX_Link and EX_RegDst should be 0
        // EX_LinkRegDst should be 2'b00 (rt destination)
        check_link_reg_dst(2'b00, "after_reset");

        // =============================================
        // Scenario: rt_destination
        // EX_Link = 0, EX_RegDst = 0 => EX_LinkRegDst = 2'b00
        // =============================================
        test_combination(1'b0, 1'b0, 2'b00, "rt_destination");

        // =============================================
        // Scenario: rd_destination
        // EX_Link = 0, EX_RegDst = 1 => EX_LinkRegDst = 2'b01
        // =============================================
        test_combination(1'b0, 1'b1, 2'b01, "rd_destination");

        // =============================================
        // Scenario: link_operation with EX_RegDst = 0
        // EX_Link = 1 => EX_LinkRegDst = 2'b10 (regardless of EX_RegDst)
        // =============================================
        test_combination(1'b1, 1'b0, 2'b10, "link_operation_regdst0");

        // =============================================
        // Scenario: link_operation with EX_RegDst = 1
        // EX_Link = 1 => EX_LinkRegDst = 2'b10 (regardless of EX_RegDst)
        // =============================================
        test_combination(1'b1, 1'b1, 2'b10, "link_operation_regdst1");

        // =============================================
        // Verify transitions between all states
        // =============================================

        // Transition: link_operation -> rt_destination
        test_combination(1'b0, 1'b0, 2'b00, "link_to_rt");

        // Transition: rt_destination -> rd_destination
        test_combination(1'b0, 1'b1, 2'b01, "rt_to_rd");

        // Transition: rd_destination -> link_operation
        test_combination(1'b1, 1'b0, 2'b10, "rd_to_link");

        // Transition: link_operation -> rd_destination
        test_combination(1'b0, 1'b1, 2'b01, "link_to_rd");

        // Transition: rd_destination -> rt_destination
        test_combination(1'b0, 1'b0, 2'b00, "rd_to_rt");

        // =============================================
        // Verify EX_LinkRegDst is combinational by checking
        // that it responds immediately after EX_Link and
        // EX_RegDst update. We test this by driving new
        // values and checking in the same cycle after
        // the registered outputs settle.
        // =============================================

        // Set up known state: rt_destination
        test_combination(1'b0, 1'b0, 2'b00, "combinational_rt_base");

        // Change to rd_destination and verify
        test_combination(1'b0, 1'b1, 2'b01, "combinational_rd");

        // Change to link_operation and verify
        test_combination(1'b1, 1'b0, 2'b10, "combinational_link");

        // =============================================
        // Test with EX_Stall: EX_Stall should cause the
        // pipeline registers to hold their values.
        // EX_LinkRegDst should reflect the held values.
        // =============================================

        // First set up a known state: rd_destination
        test_combination(1'b0, 1'b1, 2'b01, "ex_stall_setup");

        // Apply EX_Stall and change inputs
        // The pipeline registers should hold previous values
        EX_Stall  = 1'b1;
        ID_Link   = 1'b1;  // Should not propagate into pipeline register
        ID_RegDst = 1'b0;  // Should not propagate into pipeline register
        drive_and_clock();
        // EX_Link and EX_RegDst should still reflect previous values (0, 1)
        check_link_reg_dst(2'b01, "during_ex_stall");

        // Release EX_Stall; new values should propagate
        EX_Stall  = 1'b0;
        drive_and_clock();
        check_link_reg_dst(2'b10, "after_ex_stall_release");

        // =============================================
        // Test with ID_Flush: Flush should clear the
        // pipeline registers. EX_Link and EX_RegDst
        // should become 0, so EX_LinkRegDst = 2'b00.
        // =============================================

        // Set up known state: link_operation
        test_combination(1'b1, 1'b1, 2'b10, "flush_setup");

        // Apply ID_Flush
        ID_Flush  = 1'b1;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b0;
        drive_and_clock();
        // After flush, registered outputs should be cleared
        check_link_reg_dst(2'b00, "after_flush");

        // Release flush
        ID_Flush  = 1'b0;
        drive_and_clock();

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_LINK_REG_DST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
// Testbench for REQ_EXTRACT_FIELDS
// Verifies that EX_Rd and EX_Shamt are correctly extracted from EX_SignExtImm
// EX_Rd = EX_SignExtImm[15:11], EX_Shamt = EX_SignExtImm[10:6]

module tb_REQ_EXTRACT_FIELDS;
    reg __req_done = 1'b0;

    // DUT signals
    reg         clock;
    reg         reset;
    reg         ID_Flush;
    reg         ID_Stall;
    reg         EX_Stall;
    reg         ID_Link;
    reg         ID_RegDst;
    reg         ID_ALUSrcImm;
    reg  [4:0]  ID_ALUOp;
    reg         ID_Movn;
    reg         ID_Movz;
    reg         ID_LLSC;
    reg         ID_MemRead;
    reg         ID_MemWrite;
    reg         ID_MemByte;
    reg         ID_MemHalf;
    reg         ID_MemSignExtend;
    reg         ID_Left;
    reg         ID_Right;
    reg         ID_RegWrite;
    reg         ID_MemtoReg;
    reg         ID_ReverseEndian;
    reg  [4:0]  ID_Rs;
    reg  [4:0]  ID_Rt;
    reg         ID_WantRsByEX;
    reg         ID_NeedRsByEX;
    reg         ID_WantRtByEX;
    reg         ID_NeedRtByEX;
    reg         ID_KernelMode;
    reg  [31:0] ID_RestartPC;
    reg         ID_IsBDS;
    reg         ID_Trap;
    reg         ID_TrapCond;
    reg         ID_EX_CanErr;
    reg         ID_M_CanErr;
    reg  [31:0] ID_ReadData1;
    reg  [31:0] ID_ReadData2;
    reg  [16:0] ID_SignExtImm;

    wire        EX_Link;
    wire [1:0]  EX_LinkRegDst;
    wire        EX_ALUSrcImm;
    wire [4:0]  EX_ALUOp;
    wire        EX_Movn;
    wire        EX_Movz;
    wire        EX_LLSC;
    wire        EX_MemRead;
    wire        EX_MemWrite;
    wire        EX_MemByte;
    wire        EX_MemHalf;
    wire        EX_MemSignExtend;
    wire        EX_Left;
    wire        EX_Right;
    wire        EX_RegWrite;
    wire        EX_MemtoReg;
    wire        EX_ReverseEndian;
    wire [4:0]  EX_Rs;
    wire [4:0]  EX_Rt;
    wire        EX_WantRsByEX;
    wire        EX_NeedRsByEX;
    wire        EX_WantRtByEX;
    wire        EX_NeedRtByEX;
    wire        EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire        EX_IsBDS;
    wire        EX_Trap;
    wire        EX_TrapCond;
    wire        EX_EX_CanErr;
    wire        EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0]  EX_Rd;
    wire [4:0]  EX_Shamt;

    // DUT instantiation
    IDEX_Stage dut (
        .clock          (clock),
        .reset          (reset),
        .ID_Flush       (ID_Flush),
        .ID_Stall       (ID_Stall),
        .EX_Stall       (EX_Stall),
        .ID_Link        (ID_Link),
        .ID_RegDst      (ID_RegDst),
        .ID_ALUSrcImm   (ID_ALUSrcImm),
        .ID_ALUOp       (ID_ALUOp),
        .ID_Movn        (ID_Movn),
        .ID_Movz        (ID_Movz),
        .ID_LLSC        (ID_LLSC),
        .ID_MemRead     (ID_MemRead),
        .ID_MemWrite    (ID_MemWrite),
        .ID_MemByte     (ID_MemByte),
        .ID_MemHalf     (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left        (ID_Left),
        .ID_Right       (ID_Right),
        .ID_RegWrite    (ID_RegWrite),
        .ID_MemtoReg    (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs          (ID_Rs),
        .ID_Rt          (ID_Rt),
        .ID_WantRsByEX  (ID_WantRsByEX),
        .ID_NeedRsByEX  (ID_NeedRsByEX),
        .ID_WantRtByEX  (ID_WantRtByEX),
        .ID_NeedRtByEX  (ID_NeedRtByEX),
        .ID_KernelMode  (ID_KernelMode),
        .ID_RestartPC   (ID_RestartPC),
        .ID_IsBDS       (ID_IsBDS),
        .ID_Trap        (ID_Trap),
        .ID_TrapCond    (ID_TrapCond),
        .ID_EX_CanErr   (ID_EX_CanErr),
        .ID_M_CanErr    (ID_M_CanErr),
        .ID_ReadData1   (ID_ReadData1),
        .ID_ReadData2   (ID_ReadData2),
        .ID_SignExtImm  (ID_SignExtImm),
        .EX_Link        (EX_Link),
        .EX_LinkRegDst  (EX_LinkRegDst),
        .EX_ALUSrcImm   (EX_ALUSrcImm),
        .EX_ALUOp       (EX_ALUOp),
        .EX_Movn        (EX_Movn),
        .EX_Movz        (EX_Movz),
        .EX_LLSC        (EX_LLSC),
        .EX_MemRead     (EX_MemRead),
        .EX_MemWrite    (EX_MemWrite),
        .EX_MemByte     (EX_MemByte),
        .EX_MemHalf     (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left        (EX_Left),
        .EX_Right       (EX_Right),
        .EX_RegWrite    (EX_RegWrite),
        .EX_MemtoReg    (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs          (EX_Rs),
        .EX_Rt          (EX_Rt),
        .EX_WantRsByEX  (EX_WantRsByEX),
        .EX_NeedRsByEX  (EX_NeedRsByEX),
        .EX_WantRtByEX  (EX_WantRtByEX),
        .EX_NeedRtByEX  (EX_NeedRtByEX),
        .EX_KernelMode  (EX_KernelMode),
        .EX_RestartPC   (EX_RestartPC),
        .EX_IsBDS       (EX_IsBDS),
        .EX_Trap        (EX_Trap),
        .EX_TrapCond    (EX_TrapCond),
        .EX_EX_CanErr   (EX_EX_CanErr),
        .EX_M_CanErr    (EX_M_CanErr),
        .EX_ReadData1   (EX_ReadData1),
        .EX_ReadData2   (EX_ReadData2),
        .EX_SignExtImm  (EX_SignExtImm),
        .EX_Rd          (EX_Rd),
        .EX_Shamt       (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all inputs to default values
    task automatic init_inputs();
        ID_Flush        = 1'b0;
        ID_Stall        = 1'b0;
        EX_Stall        = 1'b0;
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'b0;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs           = 5'b0;
        ID_Rt           = 5'b0;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'b0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'b0;
        ID_ReadData2    = 32'b0;
        ID_SignExtImm   = 17'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to drive a test vector and check results after one clock cycle
    task automatic drive_and_check(
        input [16:0] sign_ext_imm,
        input [4:0]  expected_rd,
        input [4:0]  expected_shamt,
        input [31:0] expected_sign_ext_imm_32
    );
        ID_SignExtImm = sign_ext_imm;
        @(posedge clock);
        #1; // Small delay to allow outputs to settle

        // Check EX_Rd
        if (EX_Rd !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Got %b, expected %b (ID_SignExtImm=%b)",
                   EX_Rd, expected_rd, sign_ext_imm); end
        end

        // Check EX_Shamt
        if (EX_Shamt !== expected_shamt) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch. Got %b, expected %b (ID_SignExtImm=%b)",
                   EX_Shamt, expected_shamt, sign_ext_imm); end
        end

        // Check EX_SignExtImm
        if (EX_SignExtImm !== expected_sign_ext_imm_32) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_SignExtImm mismatch. Got %h, expected %h (ID_SignExtImm=%b)",
                   EX_SignExtImm, expected_sign_ext_imm_32, sign_ext_imm); end
        end
    endtask

    // Function to compute expected 32-bit sign-extended value
    function automatic [31:0] sign_extend_17_to_32(input [16:0] val);
        sign_extend_17_to_32 = {{15{val[16]}}, val};
    endfunction

    // Main test sequence
    initial begin
        clock = 1'b0;
        init_inputs();
        apply_reset();
        init_inputs();

        // ------------------------------------------------------------
        // Scenario 1: rd_field_nonzero
        // Set bits [15:11] to a non-zero pattern, shamt can be anything
        // ------------------------------------------------------------
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_sign_ext;

            // Test with rd=5'b10101, shamt=5'b00000
            imm_val = 17'b0_10101_00000_000000;  // bit16=0, rd=10101, shamt=00000
            exp_rd = 5'b10101;
            exp_shamt = 5'b00000;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Test with rd=5'b11111, shamt=5'b00000
            imm_val = 17'b0_11111_00000_000000;
            exp_rd = 5'b11111;
            exp_shamt = 5'b00000;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Test with rd=5'b01010, shamt=5'b00000, negative sign bit
            imm_val = 17'b1_01010_00000_000000;
            exp_rd = 5'b01010;
            exp_shamt = 5'b00000;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);
        end

        // ------------------------------------------------------------
        // Scenario 2: shamt_field_nonzero
        // Set bits [10:6] to a non-zero pattern, rd can be anything
        // ------------------------------------------------------------
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_sign_ext;

            // Test with rd=5'b00000, shamt=5'b10101
            imm_val = 17'b0_00000_10101_000000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b10101;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Test with rd=5'b00000, shamt=5'b11111
            imm_val = 17'b0_00000_11111_000000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b11111;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Test with rd=5'b00000, shamt=5'b01010, negative sign bit
            imm_val = 17'b1_00000_01010_000000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b01010;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);
        end

        // ------------------------------------------------------------
        // Scenario 3: both_fields_zero
        // Both rd and shamt fields are zero
        // ------------------------------------------------------------
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_sign_ext;

            // Test with rd=5'b00000, shamt=5'b00000, positive sign
            imm_val = 17'b0_00000_00000_000000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b00000;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Test with rd=5'b00000, shamt=5'b00000, negative sign
            imm_val = 17'b1_00000_00000_000000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b00000;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Test with all bits zero
            imm_val = 17'b0_00000_00000_000000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b00000;
            exp_sign_ext = 32'b0;
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);
        end

        // ------------------------------------------------------------
        // Additional corner cases: both fields non-zero simultaneously
        // ------------------------------------------------------------
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_sign_ext;

            // rd=5'b11111, shamt=5'b11111
            imm_val = 17'b0_11111_11111_000000;
            exp_rd = 5'b11111;
            exp_shamt = 5'b11111;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // rd=5'b10101, shamt=5'b01010
            imm_val = 17'b0_10101_01010_000000;
            exp_rd = 5'b10101;
            exp_shamt = 5'b01010;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // rd=5'b01010, shamt=5'b10101, negative sign
            imm_val = 17'b1_01010_10101_000000;
            exp_rd = 5'b01010;
            exp_shamt = 5'b10101;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);
        end

        // ------------------------------------------------------------
        // Verify that lower bits [5:0] do not affect EX_Rd or EX_Shamt
        // ------------------------------------------------------------
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_sign_ext;

            // Set lower bits to all ones, rd and shamt should still be extracted correctly
            imm_val = 17'b0_10101_01010_111111;
            exp_rd = 5'b10101;
            exp_shamt = 5'b01010;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);

            // Set lower bits to alternating pattern
            imm_val = 17'b0_11111_00000_101010;
            exp_rd = 5'b11111;
            exp_shamt = 5'b00000;
            exp_sign_ext = sign_extend_17_to_32(imm_val);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_sign_ext);
        end

        $display("PASS: [REQ_EXTRACT_FIELDS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EX_STALL u_REQ_EX_STALL();
    tb_REQ_LINK_REG_DST u_REQ_LINK_REG_DST();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EX_STALL.__req_done && u_REQ_LINK_REG_DST.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

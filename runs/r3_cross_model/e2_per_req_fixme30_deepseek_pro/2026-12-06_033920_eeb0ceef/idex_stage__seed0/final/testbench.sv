`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
// Testbench for IDEX_Stage: REQ_RESET verification
// Focus: When reset is asserted, all pipeline registers and outputs must be cleared
// to their default zero values, regardless of stall or flush conditions.

module tb_REQ_RESET;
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
    IDEX_Stage u_dut (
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

    // Task: Apply non-zero stimulus to all ID inputs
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

    // Task: Check all outputs are zero
    task check_all_outputs_zero();
        if (EX_Link !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link is %b, expected 0", EX_Link); end
        if (EX_LinkRegDst !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst is %b, expected 00", EX_LinkRegDst); end
        if (EX_ALUSrcImm !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm is %b, expected 0", EX_ALUSrcImm); end
        if (EX_ALUOp !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp is %h, expected 00", EX_ALUOp); end
        if (EX_Movn !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movn is %b, expected 0", EX_Movn); end
        if (EX_Movz !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movz is %b, expected 0", EX_Movz); end
        if (EX_LLSC !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LLSC is %b, expected 0", EX_LLSC); end
        if (EX_MemRead !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemRead is %b, expected 0", EX_MemRead); end
        if (EX_MemWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite is %b, expected 0", EX_MemWrite); end
        if (EX_MemByte !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemByte is %b, expected 0", EX_MemByte); end
        if (EX_MemHalf !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf is %b, expected 0", EX_MemHalf); end
        if (EX_MemSignExtend !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend is %b, expected 0", EX_MemSignExtend); end
        if (EX_Left !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Left is %b, expected 0", EX_Left); end
        if (EX_Right !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Right is %b, expected 0", EX_Right); end
        if (EX_RegWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite is %b, expected 0", EX_RegWrite); end
        if (EX_MemtoReg !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg is %b, expected 0", EX_MemtoReg); end
        if (EX_ReverseEndian !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian is %b, expected 0", EX_ReverseEndian); end
        if (EX_Rs !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs is %h, expected 00", EX_Rs); end
        if (EX_Rt !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt is %h, expected 00", EX_Rt); end
        if (EX_WantRsByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX is %b, expected 0", EX_WantRsByEX); end
        if (EX_NeedRsByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX is %b, expected 0", EX_NeedRsByEX); end
        if (EX_WantRtByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX is %b, expected 0", EX_WantRtByEX); end
        if (EX_NeedRtByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX is %b, expected 0", EX_NeedRtByEX); end
        if (EX_KernelMode !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode is %b, expected 0", EX_KernelMode); end
        if (EX_RestartPC !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC is %h, expected 00000000", EX_RestartPC); end
        if (EX_IsBDS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS is %b, expected 0", EX_IsBDS); end
        if (EX_Trap !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Trap is %b, expected 0", EX_Trap); end
        if (EX_TrapCond !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond is %b, expected 0", EX_TrapCond); end
        if (EX_EX_CanErr !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr is %b, expected 0", EX_EX_CanErr); end
        if (EX_M_CanErr !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr is %b, expected 0", EX_M_CanErr); end
        if (EX_ReadData1 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 is %h, expected 00000000", EX_ReadData1); end
        if (EX_ReadData2 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 is %h, expected 00000000", EX_ReadData2); end
        if (EX_SignExtImm !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm is %h, expected 00000000", EX_SignExtImm); end
        if (EX_Rd !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rd is %h, expected 00", EX_Rd); end
        if (EX_Shamt !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt is %h, expected 00", EX_Shamt); end
    endtask

    // Task: Initialize all inputs to zero
    task init_inputs_zero();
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

    // Task: Apply a clock cycle with reset deasserted, then check outputs
    task run_cycle_and_check(input string scenario);
        @(negedge clock);  // Apply stimulus away from posedge
        @(posedge clock);  // Sample after posedge
        #1;                // Small delay for output propagation
        check_all_outputs_zero();
        $display("PASS: [REQ_RESET] Scenario '%s' - all outputs zero after reset", scenario);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b0;
        init_inputs_zero();

        // Apply reset at time 0
        reset = 1'b1;
        #10; // Hold reset for one full clock cycle

        // ------------------------------------------------------------
        // Scenario 1: reset_active
        // Reset asserted with all inputs at zero
        // ------------------------------------------------------------
        init_inputs_zero();
        reset = 1'b1;
        run_cycle_and_check("reset_active");

        // ------------------------------------------------------------
        // Scenario 2: reset_with_stall
        // Reset asserted while ID_Stall and EX_Stall are active
        // and all other inputs are non-zero
        // ------------------------------------------------------------
        apply_nonzero_stimulus();
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        reset = 1'b1;
        run_cycle_and_check("reset_with_stall");

        // ------------------------------------------------------------
        // Scenario 3: reset_with_flush
        // Reset asserted while ID_Flush is active
        // and all other inputs are non-zero
        // ------------------------------------------------------------
        apply_nonzero_stimulus();
        ID_Flush = 1'b1;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        reset = 1'b1;
        run_cycle_and_check("reset_with_flush");

        // ------------------------------------------------------------
        // Additional check: reset asserted with all control signals active
        // (stall + flush simultaneously)
        // ------------------------------------------------------------
        apply_nonzero_stimulus();
        ID_Flush = 1'b1;
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        reset = 1'b1;
        run_cycle_and_check("reset_with_stall_and_flush");

        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
// Testbench for REQ_EXTRACT_FIELDS
// Verifies that EX_Rd and EX_Shamt are correctly extracted from EX_SignExtImm
// EX_Rd = EX_SignExtImm[15:11], EX_Shamt = EX_SignExtImm[10:6]
// EX_SignExtImm is a 32-bit sign-extended version of the 17-bit ID_SignExtImm

module tb_REQ_EXTRACT_FIELDS;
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

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to initialize all ID inputs to default values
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

    // Function to compute the expected 32-bit sign-extended immediate
    function automatic [31:0] compute_EX_SignExtImm(input [16:0] id_sign_ext_imm);
        if (id_sign_ext_imm[16])
            compute_EX_SignExtImm = {15'h7FFF, id_sign_ext_imm};
        else
            compute_EX_SignExtImm = {15'h0000, id_sign_ext_imm};
    endfunction

    // Task to drive a test vector and check EX_Rd and EX_Shamt
    // Drives ID_SignExtImm, waits for DUT to capture and propagate,
    // then checks outputs.
    task automatic check_extract_fields(
        input [16:0] sign_ext_imm
    );
        logic [31:0] expected_sign_ext_imm;
        logic [4:0]  expected_rd;
        logic [4:0]  expected_shamt;

        // Compute expected 32-bit sign-extended value
        expected_sign_ext_imm = compute_EX_SignExtImm(sign_ext_imm);

        // Extract expected fields from the 32-bit value
        // EX_Rd = EX_SignExtImm[15:11]
        expected_rd = expected_sign_ext_imm[15:11];
        // EX_Shamt = EX_SignExtImm[10:6]
        expected_shamt = expected_sign_ext_imm[10:6];

        // Drive the input away from the clock edge
        ID_SignExtImm <= sign_ext_imm;
        @(posedge clock);  // DUT samples ID_SignExtImm on this edge

        // Wait one more cycle for the registered outputs to update
        @(posedge clock);

        // Check EX_Rd
        if (EX_Rd !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. ID_SignExtImm=0x%05x, EX_SignExtImm=0x%08x, Expected=0x%02x, Got=0x%02x",
                   sign_ext_imm, expected_sign_ext_imm, expected_rd, EX_Rd); end
        end

        // Check EX_Shamt
        if (EX_Shamt !== expected_shamt) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch. ID_SignExtImm=0x%05x, EX_SignExtImm=0x%08x, Expected=0x%02x, Got=0x%02x",
                   sign_ext_imm, expected_sign_ext_imm, expected_shamt, EX_Shamt); end
        end
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        init_id_inputs();
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: rd_field_nonzero
        // Set bits [15:11] to a non-zero value, bits [10:6] to zero
        // For positive sign-extended: EX_SignExtImm[15:11] = ID_SignExtImm[15:11]
        // ------------------------------------------------------------
        $display("Test: rd_field_nonzero");
        // ID_SignExtImm[16]=0, [15:11]=5'b10101, [10:6]=5'b00000
        // EX_SignExtImm = {15'h0000, 17'b0_10101_00000_00000}
        // EX_Rd = 5'b10101, EX_Shamt = 5'b00000
        check_extract_fields(17'b0_10101_00000_00000);

        // Another non-zero rd value
        check_extract_fields(17'b0_11111_00000_00000);

        // Another non-zero rd value
        check_extract_fields(17'b0_01010_00000_00000);

        // ------------------------------------------------------------
        // Scenario 2: shamt_field_nonzero
        // Set bits [10:6] to a non-zero value, bits [15:11] to zero
        // ------------------------------------------------------------
        $display("Test: shamt_field_nonzero");
        check_extract_fields(17'b0_00000_10101_00000);

        // Another non-zero shamt value
        check_extract_fields(17'b0_00000_11111_00000);

        // Another non-zero shamt value
        check_extract_fields(17'b0_00000_01010_00000);

        // ------------------------------------------------------------
        // Scenario 3: both_fields_zero
        // Set both fields to zero
        // ------------------------------------------------------------
        $display("Test: both_fields_zero");
        check_extract_fields(17'b0_00000_00000_00000);

        // Another both zero with other bits set
        check_extract_fields(17'b1_00000_00000_11111);

        // ------------------------------------------------------------
        // Scenario 4: both_fields_nonzero (additional corner case)
        // Set both fields to non-zero values simultaneously
        // ------------------------------------------------------------
        $display("Test: both_fields_nonzero");
        check_extract_fields(17'b0_10101_01010_00000);

        check_extract_fields(17'b0_11111_11111_00000);

        check_extract_fields(17'b1_01010_10101_11111);

        // ------------------------------------------------------------
        // Scenario 5: Verify that EX_SignExtImm is correctly sign-extended
        // and that EX_Rd/EX_Shamt are extracted from the 32-bit result
        // ------------------------------------------------------------
        $display("Test: sign extension and field extraction");
        // Positive sign-extended immediate (bit 16 = 0)
        // EX_SignExtImm = {15'h0000, 17'b0_10101_01010_00000}
        // EX_Rd = 5'b10101, EX_Shamt = 5'b01010
        check_extract_fields(17'b0_10101_01010_00000);

        // Negative sign-extended immediate (bit 16 = 1)
        // EX_SignExtImm = {15'h7FFF, 17'b1_10101_01010_00000}
        // EX_Rd = EX_SignExtImm[15:11] = 5'b10101
        // EX_Shamt = EX_SignExtImm[10:6] = 5'b01010
        check_extract_fields(17'b1_10101_01010_00000);

        // ------------------------------------------------------------
        // Scenario 6: Verify negative sign extension with non-zero fields
        // The upper 15 bits are all 1's, but bits [15:11] and [10:6]
        // still come from the original 17-bit value
        // ------------------------------------------------------------
        $display("Test: negative sign extension field extraction");
        // ID_SignExtImm = 17'b1_00001_00010_00000
        // EX_SignExtImm = {15'h7FFF, 17'b1_00001_00010_00000}
        // EX_Rd = 5'b00001, EX_Shamt = 5'b00010
        check_extract_fields(17'b1_00001_00010_00000);

        // ID_SignExtImm = 17'b1_11111_11111_00000
        // EX_SignExtImm = {15'h7FFF, 17'b1_11111_11111_00000}
        // EX_Rd = 5'b11111, EX_Shamt = 5'b11111
        check_extract_fields(17'b1_11111_11111_00000);

        // All tests passed
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

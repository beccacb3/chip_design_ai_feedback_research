// Testbench for IDEX_Stage module
// Covers all requirement groups: REQ_RESET, REQ_EX_STALL, REQ_NORMAL_PASS_THROUGH,
// REQ_ID_STALL_OR_FLUSH, REQ_SIGN_EXTEND_IMMEDIATE, REQ_LINK_REG_DST, REQ_EXTRACT_FIELDS

`timescale 1ns / 1ps

module tb_IDEX_Stage;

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
    always #5 clock = ~clock;  // 100 MHz clock

    // Task to initialize all ID inputs to known values
    task automatic init_id_inputs;
        ID_Flush        = 1'b0;
        ID_Stall        = 1'b0;
        EX_Stall        = 1'b0;
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'h00;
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
        ID_Rs           = 5'h00;
        ID_Rt           = 5'h00;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'h00000000;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'h00000000;
        ID_ReadData2    = 32'h00000000;
        ID_SignExtImm   = 17'h00000;
    endtask

    // Task to apply reset and check all outputs are zero
    task automatic check_reset;
        // Wait a few cycles with reset active
        repeat(3) @(posedge clock);
        // Check all registered outputs are zero
        if (EX_Link !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: EX_Link not zero after reset");
        if (EX_ALUSrcImm !== 1'b0)     $fatal(1, "[REQ_RESET] FAIL: EX_ALUSrcImm not zero after reset");
        if (EX_ALUOp !== 5'h00)        $fatal(1, "[REQ_RESET] FAIL: EX_ALUOp not zero after reset");
        if (EX_Movn !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: EX_Movn not zero after reset");
        if (EX_Movz !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: EX_Movz not zero after reset");
        if (EX_LLSC !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: EX_LLSC not zero after reset");
        if (EX_MemRead !== 1'b0)       $fatal(1, "[REQ_RESET] FAIL: EX_MemRead not zero after reset");
        if (EX_MemWrite !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: EX_MemWrite not zero after reset");
        if (EX_MemByte !== 1'b0)       $fatal(1, "[REQ_RESET] FAIL: EX_MemByte not zero after reset");
        if (EX_MemHalf !== 1'b0)       $fatal(1, "[REQ_RESET] FAIL: EX_MemHalf not zero after reset");
        if (EX_MemSignExtend !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: EX_MemSignExtend not zero after reset");
        if (EX_Left !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: EX_Left not zero after reset");
        if (EX_Right !== 1'b0)         $fatal(1, "[REQ_RESET] FAIL: EX_Right not zero after reset");
        if (EX_RegWrite !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: EX_RegWrite not zero after reset");
        if (EX_MemtoReg !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: EX_MemtoReg not zero after reset");
        if (EX_ReverseEndian !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: EX_ReverseEndian not zero after reset");
        if (EX_Rs !== 5'h00)           $fatal(1, "[REQ_RESET] FAIL: EX_Rs not zero after reset");
        if (EX_Rt !== 5'h00)           $fatal(1, "[REQ_RESET] FAIL: EX_Rt not zero after reset");
        if (EX_WantRsByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: EX_WantRsByEX not zero after reset");
        if (EX_NeedRsByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: EX_NeedRsByEX not zero after reset");
        if (EX_WantRtByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: EX_WantRtByEX not zero after reset");
        if (EX_NeedRtByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: EX_NeedRtByEX not zero after reset");
        if (EX_KernelMode !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: EX_KernelMode not zero after reset");
        if (EX_RestartPC !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: EX_RestartPC not zero after reset");
        if (EX_IsBDS !== 1'b0)         $fatal(1, "[REQ_RESET] FAIL: EX_IsBDS not zero after reset");
        if (EX_Trap !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: EX_Trap not zero after reset");
        if (EX_TrapCond !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: EX_TrapCond not zero after reset");
        if (EX_EX_CanErr !== 1'b0)     $fatal(1, "[REQ_RESET] FAIL: EX_EX_CanErr not zero after reset");
        if (EX_M_CanErr !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: EX_M_CanErr not zero after reset");
        if (EX_ReadData1 !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: EX_ReadData1 not zero after reset");
        if (EX_ReadData2 !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: EX_ReadData2 not zero after reset");
        // Check combinational outputs derived from registered values
        if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: EX_SignExtImm not zero after reset");
        if (EX_Rd !== 5'h00)           $fatal(1, "[REQ_RESET] FAIL: EX_Rd not zero after reset");
        if (EX_Shamt !== 5'h00)        $fatal(1, "[REQ_RESET] FAIL: EX_Shamt not zero after reset");
        if (EX_LinkRegDst !== 2'b00)   $fatal(1, "[REQ_RESET] FAIL: EX_LinkRegDst not zero after reset");
    endtask

    // Task to set random non-zero values on all ID inputs
    task automatic set_random_id_inputs;
        ID_Flush        = 1'b0;
        ID_Stall        = 1'b0;
        EX_Stall        = 1'b0;
        ID_Link         = 1'b1;
        ID_RegDst       = 1'b1;
        ID_ALUSrcImm    = 1'b1;
        ID_ALUOp        = 5'h1F;
        ID_Movn         = 1'b1;
        ID_Movz         = 1'b1;
        ID_LLSC         = 1'b1;
        ID_MemRead      = 1'b1;
        ID_MemWrite     = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend = 1'b1;
        ID_Left         = 1'b1;
        ID_Right        = 1'b1;
        ID_RegWrite     = 1'b1;
        ID_MemtoReg     = 1'b1;
        ID_ReverseEndian = 1'b1;
        ID_Rs           = 5'h1A;
        ID_Rt           = 5'h0B;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        ID_KernelMode   = 1'b1;
        ID_RestartPC    = 32'hDEADBEEF;
        ID_IsBDS        = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_ReadData1    = 32'hAAAAAAAA;
        ID_ReadData2    = 32'h55555555;
        ID_SignExtImm   = 17'h1ABCD;
    endtask

    // Task to check that all registered outputs match the current ID inputs
    // (for normal pass-through or when ID inputs should be captured)
    task automatic check_outputs_match_id;
        if (EX_Link !== ID_Link)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ALUSrcImm mismatch");
        if (EX_ALUOp !== ID_ALUOp)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ALUOp mismatch");
        if (EX_Movn !== ID_Movn)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Movn mismatch");
        if (EX_Movz !== ID_Movz)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Movz mismatch");
        if (EX_LLSC !== ID_LLSC)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_LLSC mismatch");
        if (EX_MemRead !== ID_MemRead)           $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemRead mismatch");
        if (EX_MemWrite !== ID_MemWrite)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemWrite mismatch");
        if (EX_MemByte !== ID_MemByte)           $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemByte mismatch");
        if (EX_MemHalf !== ID_MemHalf)           $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemHalf mismatch");
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemSignExtend mismatch");
        if (EX_Left !== ID_Left)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Left mismatch");
        if (EX_Right !== ID_Right)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Right mismatch");
        if (EX_RegWrite !== ID_RegWrite)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_RegWrite mismatch");
        if (EX_MemtoReg !== ID_MemtoReg)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemtoReg mismatch");
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ReverseEndian mismatch");
        if (EX_Rs !== ID_Rs)                     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Rs mismatch");
        if (EX_Rt !== ID_Rt)                     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Rt mismatch");
        if (EX_WantRsByEX !== ID_WantRsByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_WantRsByEX mismatch");
        if (EX_NeedRsByEX !== ID_NeedRsByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_NeedRsByEX mismatch");
        if (EX_WantRtByEX !== ID_WantRtByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_WantRtByEX mismatch");
        if (EX_NeedRtByEX !== ID_NeedRtByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_NeedRtByEX mismatch");
        if (EX_KernelMode !== ID_KernelMode)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_KernelMode mismatch");
        if (EX_RestartPC !== ID_RestartPC)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_RestartPC mismatch");
        if (EX_IsBDS !== ID_IsBDS)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_IsBDS mismatch");
        if (EX_Trap !== ID_Trap)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Trap mismatch");
        if (EX_TrapCond !== ID_TrapCond)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_TrapCond mismatch");
        if (EX_EX_CanErr !== ID_EX_CanErr)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_EX_CanErr mismatch");
        if (EX_M_CanErr !== ID_M_CanErr)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_M_CanErr mismatch");
        if (EX_ReadData1 !== ID_ReadData1)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ReadData2 mismatch");
    endtask

    // Task to check that specific control signals are zeroed (for ID stall/flush)
    // Per specification: ALUOp, memory access, register write, trap, error,
    // and register-usage signals must be cleared. EX_TrapCond is NOT in this list.
    task automatic check_control_signals_zeroed;
        if (EX_ALUOp !== 5'h00)        $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_ALUOp not zeroed");
        if (EX_MemRead !== 1'b0)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemRead not zeroed");
        if (EX_MemWrite !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemWrite not zeroed");
        if (EX_RegWrite !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_RegWrite not zeroed");
        if (EX_Trap !== 1'b0)          $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Trap not zeroed");
        if (EX_EX_CanErr !== 1'b0)     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_EX_CanErr not zeroed");
        if (EX_M_CanErr !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_M_CanErr not zeroed");
        if (EX_WantRsByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_WantRsByEX not zeroed");
        if (EX_NeedRsByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_NeedRsByEX not zeroed");
        if (EX_WantRtByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_WantRtByEX not zeroed");
        if (EX_NeedRtByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_NeedRtByEX not zeroed");
    endtask

    // Task to check that non-zeroed signals still match ID inputs (for ID stall/flush)
    task automatic check_nonzeroed_signals_match_id;
        if (EX_Link !== ID_Link)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_ALUSrcImm mismatch");
        if (EX_Movn !== ID_Movn)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Movn mismatch");
        if (EX_Movz !== ID_Movz)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Movz mismatch");
        if (EX_LLSC !== ID_LLSC)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_LLSC mismatch");
        if (EX_MemByte !== ID_MemByte)           $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemByte mismatch");
        if (EX_MemHalf !== ID_MemHalf)           $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemHalf mismatch");
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemSignExtend mismatch");
        if (EX_Left !== ID_Left)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Left mismatch");
        if (EX_Right !== ID_Right)               $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Right mismatch");
        if (EX_MemtoReg !== ID_MemtoReg)         $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemtoReg mismatch");
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_ReverseEndian mismatch");
        if (EX_Rs !== ID_Rs)                     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Rs mismatch");
        if (EX_Rt !== ID_Rt)                     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_Rt mismatch");
        if (EX_KernelMode !== ID_KernelMode)     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_KernelMode mismatch");
        if (EX_RestartPC !== ID_RestartPC)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_RestartPC mismatch");
        if (EX_IsBDS !== ID_IsBDS)               $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_IsBDS mismatch");
        if (EX_TrapCond !== ID_TrapCond)         $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_TrapCond mismatch");
        if (EX_ReadData1 !== ID_ReadData1)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_ReadData2 mismatch");
    endtask

    // Function to compute expected sign-extended value
    function automatic [31:0] compute_sign_ext_imm(input [16:0] imm);
        if (imm[16])
            compute_sign_ext_imm = {15'h7FFF, imm};
        else
            compute_sign_ext_imm = {15'h0000, imm};
    endfunction

    // Function to compute expected EX_LinkRegDst
    function automatic [1:0] compute_link_reg_dst(input link, input reg_dst);
        if (link)
            compute_link_reg_dst = 2'b10;
        else if (reg_dst)
            compute_link_reg_dst = 2'b01;
        else
            compute_link_reg_dst = 2'b00;
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        init_id_inputs();

        // Apply reset and check
        $display("=== [REQ_RESET] Testing reset_active ===");
        check_reset();

        // Release reset
        @(negedge clock);
        reset = 1'b0;
        @(posedge clock); // one cycle to come out of reset

        // =============================================
        // [REQ_RESET] reset_with_stall
        // =============================================
        $display("=== [REQ_RESET] Testing reset_with_stall ===");
        set_random_id_inputs();
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        @(negedge clock);
        reset = 1'b1;
        @(posedge clock);
        check_reset();
        @(negedge clock);
        reset = 1'b0;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);

        // =============================================
        // [REQ_RESET] reset_with_flush
        // =============================================
        $display("=== [REQ_RESET] Testing reset_with_flush ===");
        set_random_id_inputs();
        ID_Flush = 1'b1;
        @(negedge clock);
        reset = 1'b1;
        @(posedge clock);
        check_reset();
        @(negedge clock);
        reset = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);

        // =============================================
        // [REQ_NORMAL_PASS_THROUGH] normal_operation
        // =============================================
        $display("=== [REQ_NORMAL_PASS_THROUGH] Testing normal_operation ===");
        set_random_id_inputs();
        @(negedge clock); // apply inputs away from edge
        @(posedge clock); // capture
        @(negedge clock); // check after posedge
        check_outputs_match_id();
        // Also check combinational outputs
        if (EX_SignExtImm !== compute_sign_ext_imm(ID_SignExtImm))
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: EX_SignExtImm mismatch in normal operation");
        if (EX_LinkRegDst !== compute_link_reg_dst(EX_Link, ID_RegDst))
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: EX_LinkRegDst mismatch in normal operation");
        if (EX_Rd !== EX_SignExtImm[15:11])
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Rd mismatch in normal operation");
        if (EX_Shamt !== EX_SignExtImm[10:6])
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Shamt mismatch in normal operation");

        // =============================================
        // [REQ_NORMAL_PASS_THROUGH] normal_with_data
        // =============================================
        $display("=== [REQ_NORMAL_PASS_THROUGH] Testing normal_with_data ===");
        init_id_inputs();
        ID_ReadData1 = 32'h12345678;
        ID_ReadData2 = 32'h9ABCDEF0;
        ID_RestartPC = 32'hF00DBABE;
        ID_Rs = 5'h1F;
        ID_Rt = 5'h0E;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ReadData1 !== 32'h12345678) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== 32'h9ABCDEF0) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ReadData2 mismatch");
        if (EX_RestartPC !== 32'hF00DBABE) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_RestartPC mismatch");
        if (EX_Rs !== 5'h1F)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Rs mismatch");
        if (EX_Rt !== 5'h0E)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Rt mismatch");

        // =============================================
        // [REQ_NORMAL_PASS_THROUGH] normal_with_control
        // =============================================
        $display("=== [REQ_NORMAL_PASS_THROUGH] Testing normal_with_control ===");
        init_id_inputs();
        ID_Link = 1'b1;
        ID_RegDst = 1'b1;
        ID_ALUSrcImm = 1'b1;
        ID_ALUOp = 5'h0A;
        ID_Movn = 1'b1;
        ID_Movz = 1'b1;
        ID_LLSC = 1'b1;
        ID_MemRead = 1'b1;
        ID_MemWrite = 1'b1;
        ID_MemByte = 1'b1;
        ID_MemHalf = 1'b1;
        ID_MemSignExtend = 1'b1;
        ID_Left = 1'b1;
        ID_Right = 1'b1;
        ID_RegWrite = 1'b1;
        ID_MemtoReg = 1'b1;
        ID_ReverseEndian = 1'b1;
        ID_WantRsByEX = 1'b1;
        ID_NeedRsByEX = 1'b1;
        ID_WantRtByEX = 1'b1;
        ID_NeedRtByEX = 1'b1;
        ID_KernelMode = 1'b1;
        ID_IsBDS = 1'b1;
        ID_Trap = 1'b1;
        ID_TrapCond = 1'b1;
        ID_EX_CanErr = 1'b1;
        ID_M_CanErr = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_outputs_match_id();

        // =============================================
        // [REQ_EX_STALL] ex_stall_active
        // =============================================
        $display("=== [REQ_EX_STALL] Testing ex_stall_active ===");
        // First, load a known state
        set_random_id_inputs();
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Now assert EX_Stall and change ID inputs
        EX_Stall = 1'b1;
        ID_Link = 1'b0;
        ID_RegDst = 1'b0;
        ID_ALUSrcImm = 1'b0;
        ID_ALUOp = 5'h00;
        ID_Movn = 1'b0;
        ID_Movz = 1'b0;
        ID_LLSC = 1'b0;
        ID_MemRead = 1'b0;
        ID_MemWrite = 1'b0;
        ID_MemByte = 1'b0;
        ID_MemHalf = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left = 1'b0;
        ID_Right = 1'b0;
        ID_RegWrite = 1'b0;
        ID_MemtoReg = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs = 5'h00;
        ID_Rt = 5'h00;
        ID_WantRsByEX = 1'b0;
        ID_NeedRsByEX = 1'b0;
        ID_WantRtByEX = 1'b0;
        ID_NeedRtByEX = 1'b0;
        ID_KernelMode = 1'b0;
        ID_RestartPC = 32'h00000000;
        ID_IsBDS = 1'b0;
        ID_Trap = 1'b0;
        ID_TrapCond = 1'b0;
        ID_EX_CanErr = 1'b0;
        ID_M_CanErr = 1'b0;
        ID_ReadData1 = 32'h00000000;
        ID_ReadData2 = 32'h00000000;
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Outputs should still hold the previous values (from set_random_id_inputs)
        if (EX_Link !== 1'b1)          $fatal(1, "[REQ_EX_STALL] FAIL: EX_Link not held during EX_Stall");
        if (EX_ALUSrcImm !== 1'b1)     $fatal(1, "[REQ_EX_STALL] FAIL: EX_ALUSrcImm not held during EX_Stall");
        if (EX_ALUOp !== 5'h1F)        $fatal(1, "[REQ_EX_STALL] FAIL: EX_ALUOp not held during EX_Stall");
        if (EX_Movn !== 1'b1)          $fatal(1, "[REQ_EX_STALL] FAIL: EX_Movn not held during EX_Stall");
        if (EX_Movz !== 1'b1)          $fatal(1, "[REQ_EX_STALL] FAIL: EX_Movz not held during EX_Stall");
        if (EX_LLSC !== 1'b1)          $fatal(1, "[REQ_EX_STALL] FAIL: EX_LLSC not held during EX_Stall");
        if (EX_MemRead !== 1'b1)       $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemRead not held during EX_Stall");
        if (EX_MemWrite !== 1'b1)      $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemWrite not held during EX_Stall");
        if (EX_MemByte !== 1'b1)       $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemByte not held during EX_Stall");
        if (EX_MemHalf !== 1'b1)       $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemHalf not held during EX_Stall");
        if (EX_MemSignExtend !== 1'b1) $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemSignExtend not held during EX_Stall");
        if (EX_Left !== 1'b1)          $fatal(1, "[REQ_EX_STALL] FAIL: EX_Left not held during EX_Stall");
        if (EX_Right !== 1'b1)         $fatal(1, "[REQ_EX_STALL] FAIL: EX_Right not held during EX_Stall");
        if (EX_RegWrite !== 1'b1)      $fatal(1, "[REQ_EX_STALL] FAIL: EX_RegWrite not held during EX_Stall");
        if (EX_MemtoReg !== 1'b1)      $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemtoReg not held during EX_Stall");
        if (EX_ReverseEndian !== 1'b1) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReverseEndian not held during EX_Stall");
        if (EX_Rs !== 5'h1A)           $fatal(1, "[REQ_EX_STALL] FAIL: EX_Rs not held during EX_Stall");
        if (EX_Rt !== 5'h0B)           $fatal(1, "[REQ_EX_STALL] FAIL: EX_Rt not held during EX_Stall");
        if (EX_WantRsByEX !== 1'b1)    $fatal(1, "[REQ_EX_STALL] FAIL: EX_WantRsByEX not held during EX_Stall");
        if (EX_NeedRsByEX !== 1'b1)    $fatal(1, "[REQ_EX_STALL] FAIL: EX_NeedRsByEX not held during EX_Stall");
        if (EX_WantRtByEX !== 1'b1)    $fatal(1, "[REQ_EX_STALL] FAIL: EX_WantRtByEX not held during EX_Stall");
        if (EX_NeedRtByEX !== 1'b1)    $fatal(1, "[REQ_EX_STALL] FAIL: EX_NeedRtByEX not held during EX_Stall");
        if (EX_KernelMode !== 1'b1)    $fatal(1, "[REQ_EX_STALL] FAIL: EX_KernelMode not held during EX_Stall");
        if (EX_RestartPC !== 32'hDEADBEEF) $fatal(1, "[REQ_EX_STALL] FAIL: EX_RestartPC not held during EX_Stall");
        if (EX_IsBDS !== 1'b1)         $fatal(1, "[REQ_EX_STALL] FAIL: EX_IsBDS not held during EX_Stall");
        if (EX_Trap !== 1'b1)          $fatal(1, "[REQ_EX_STALL] FAIL: EX_Trap not held during EX_Stall");
        if (EX_TrapCond !== 1'b1)      $fatal(1, "[REQ_EX_STALL] FAIL: EX_TrapCond not held during EX_Stall");
        if (EX_EX_CanErr !== 1'b1)     $fatal(1, "[REQ_EX_STALL] FAIL: EX_EX_CanErr not held during EX_Stall");
        if (EX_M_CanErr !== 1'b1)      $fatal(1, "[REQ_EX_STALL] FAIL: EX_M_CanErr not held during EX_Stall");
        if (EX_ReadData1 !== 32'hAAAAAAAA) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReadData1 not held during EX_Stall");
        if (EX_ReadData2 !== 32'h55555555) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReadData2 not held during EX_Stall");
        EX_Stall = 1'b0;

        // =============================================
        // [REQ_EX_STALL] ex_stall_with_id_stall
        // =============================================
        $display("=== [REQ_EX_STALL] Testing ex_stall_with_id_stall ===");
        // Load a known state
        init_id_inputs();
        ID_ReadData1 = 32'h11111111;
        ID_ReadData2 = 32'h22222222;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Assert both EX_Stall and ID_Stall, change inputs
        EX_Stall = 1'b1;
        ID_Stall = 1'b1;
        ID_ReadData1 = 32'h33333333;
        ID_ReadData2 = 32'h44444444;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // EX_Stall should dominate, outputs should hold previous values
        if (EX_ReadData1 !== 32'h11111111) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReadData1 not held with ID_Stall");
        if (EX_ReadData2 !== 32'h22222222) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReadData2 not held with ID_Stall");
        EX_Stall = 1'b0;
        ID_Stall = 1'b0;

        // =============================================
        // [REQ_EX_STALL] ex_stall_with_flush
        // =============================================
        $display("=== [REQ_EX_STALL] Testing ex_stall_with_flush ===");
        // Load a known state
        init_id_inputs();
        ID_Link = 1'b1;
        ID_RegDst = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Assert both EX_Stall and ID_Flush, change inputs
        EX_Stall = 1'b1;
        ID_Flush = 1'b1;
        ID_Link = 1'b0;
        ID_RegDst = 1'b0;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // EX_Stall should dominate, outputs should hold previous values
        if (EX_Link !== 1'b1)    $fatal(1, "[REQ_EX_STALL] FAIL: EX_Link not held with ID_Flush");
        // EX_LinkRegDst should reflect held EX_Link and EX_RegDst (internal)
        // Since EX_Link=1, EX_LinkRegDst should be 2'b10
        if (EX_LinkRegDst !== 2'b10) $fatal(1, "[REQ_EX_STALL] FAIL: EX_LinkRegDst not 2'b10 with ID_Flush");
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;

        // =============================================
        // [REQ_EX_STALL] stall_with_changed_operand
        // =============================================
        $display("=== [REQ_EX_STALL] Testing stall_with_changed_operand ===");
        // Load a known state
        init_id_inputs();
        ID_ReadData1 = 32'hCAFECAFE;
        ID_ReadData2 = 32'hBEEFBEEF;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Assert EX_Stall and change operands
        EX_Stall = 1'b1;
        ID_ReadData1 = 32'hDEADDEAD;
        ID_ReadData2 = 32'hFACEFACE;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ReadData1 !== 32'hCAFECAFE) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReadData1 changed during EX_Stall");
        if (EX_ReadData2 !== 32'hBEEFBEEF) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ReadData2 changed during EX_Stall");
        EX_Stall = 1'b0;

        // =============================================
        // [REQ_ID_STALL_OR_FLUSH] id_stall_active
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing id_stall_active ===");
        set_random_id_inputs();
        ID_Stall = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_control_signals_zeroed();
        check_nonzeroed_signals_match_id();
        ID_Stall = 1'b0;

        // =============================================
        // [REQ_ID_STALL_OR_FLUSH] id_flush_active
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing id_flush_active ===");
        set_random_id_inputs();
        ID_Flush = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_control_signals_zeroed();
        check_nonzeroed_signals_match_id();
        ID_Flush = 1'b0;

        // =============================================
        // [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing id_stall_with_aluop ===");
        init_id_inputs();
        ID_ALUOp = 5'h1F;
        ID_Stall = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ALUOp !== 5'h00) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_ALUOp not zeroed during ID_Stall");
        ID_Stall = 1'b0;

        // =============================================
        // [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing id_flush_with_memread ===");
        init_id_inputs();
        ID_MemRead = 1'b1;
        ID_Flush = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_MemRead !== 1'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemRead not zeroed during ID_Flush");
        ID_Flush = 1'b0;

        // =============================================
        // [REQ_ID_STALL_OR_FLUSH] stall_with_register_write
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing stall_with_register_write ===");
        init_id_inputs();
        ID_RegWrite = 1'b1;
        ID_Stall = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_RegWrite !== 1'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_RegWrite not zeroed during ID_Stall");
        ID_Stall = 1'b0;

        // =============================================
        // [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing flush_with_memory_write ===");
        init_id_inputs();
        ID_MemWrite = 1'b1;
        ID_Flush = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_MemWrite !== 1'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemWrite not zeroed during ID_Flush");
        ID_Flush = 1'b0;

        // =============================================
        // [REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate
        // =============================================
        $display("=== [REQ_SIGN_EXTEND_IMMEDIATE] Testing positive_immediate ===");
        init_id_inputs();
        ID_SignExtImm = 17'h0ABCD; // bit 16 = 0, positive
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== {15'h0000, ID_SignExtImm})
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: Positive immediate not zero-extended correctly");

        // =============================================
        // [REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate
        // =============================================
        $display("=== [REQ_SIGN_EXTEND_IMMEDIATE] Testing negative_immediate ===");
        init_id_inputs();
        ID_SignExtImm = 17'h1FEDC; // bit 16 = 1, negative
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== {15'h7FFF, ID_SignExtImm})
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: Negative immediate not sign-extended correctly");

        // =============================================
        // [REQ_SIGN_EXTEND_IMMEDIATE] zero_immediate
        // =============================================
        $display("=== [REQ_SIGN_EXTEND_IMMEDIATE] Testing zero_immediate ===");
        init_id_inputs();
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00000000)
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: Zero immediate not extended correctly");

        // =============================================
        // [REQ_LINK_REG_DST] link_operation
        // =============================================
        $display("=== [REQ_LINK_REG_DST] Testing link_operation ===");
        init_id_inputs();
        ID_Link = 1'b1;
        ID_RegDst = 1'b0; // RegDst should be ignored when Link=1
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b10)
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: EX_LinkRegDst not 2'b10 for link operation");

        // =============================================
        // [REQ_LINK_REG_DST] rd_destination
        // =============================================
        $display("=== [REQ_LINK_REG_DST] Testing rd_destination ===");
        init_id_inputs();
        ID_Link = 1'b0;
        ID_RegDst = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b01)
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: EX_LinkRegDst not 2'b01 for rd destination");

        // =============================================
        // [REQ_LINK_REG_DST] rt_destination
        // =============================================
        $display("=== [REQ_LINK_REG_DST] Testing rt_destination ===");
        init_id_inputs();
        ID_Link = 1'b0;
        ID_RegDst = 1'b0;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b00)
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: EX_LinkRegDst not 2'b00 for rt destination");

        // =============================================
        // [REQ_EXTRACT_FIELDS] rd_field_nonzero
        // =============================================
        $display("=== [REQ_EXTRACT_FIELDS] Testing rd_field_nonzero ===");
        init_id_inputs();
        // Set immediate so that bits [15:11] are non-zero
        ID_SignExtImm = 17'h0F8E0; // bits [15:11] = 5'h1F, bits [10:6] = 5'h07
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'h1F)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Rd not extracted correctly (expected 0x1F)");
        if (EX_Shamt !== 5'h07)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Shamt not extracted correctly (expected 0x07)");

        // =============================================
        // [REQ_EXTRACT_FIELDS] shamt_field_nonzero
        // =============================================
        $display("=== [REQ_EXTRACT_FIELDS] Testing shamt_field_nonzero ===");
        init_id_inputs();
        // Set immediate so that bits [10:6] are non-zero, bits [15:11] zero
        ID_SignExtImm = 17'h00420; // bits [15:11] = 5'h00, bits [10:6] = 5'h10
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'h00)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Rd not zero when expected");
        if (EX_Shamt !== 5'h10)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Shamt not extracted correctly (expected 0x10)");

        // =============================================
        // [REQ_EXTRACT_FIELDS] both_fields_zero
        // =============================================
        $display("=== [REQ_EXTRACT_FIELDS] Testing both_fields_zero ===");
        init_id_inputs();
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'h00)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Rd not zero when both fields zero");
        if (EX_Shamt !== 5'h00)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Shamt not zero when both fields zero");

        // =============================================
        // Additional corner case: ID_Stall with ID_Flush simultaneously
        // (ID_Stall or ID_Flush condition)
        // =============================================
        $display("=== [REQ_ID_STALL_OR_FLUSH] Testing id_stall_and_flush ===");
        set_random_id_inputs();
        ID_Stall = 1'b1;
        ID_Flush = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_control_signals_zeroed();
        check_nonzeroed_signals_match_id();
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;

        // =============================================
        // Additional corner case: Transition from EX_Stall to normal
        // =============================================
        $display("=== Testing transition from EX_Stall to normal ===");
        init_id_inputs();
        ID_ReadData1 = 32'hA5A5A5A5;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1'b1;
        ID_ReadData1 = 32'h5A5A5A5A;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Should hold old value
        if (EX_ReadData1 !== 32'hA5A5A5A5) $fatal(1, "FAIL: EX_ReadData1 not held during EX_Stall before transition");
        EX_Stall = 1'b0;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Now should capture new value
        if (EX_ReadData1 !== 32'h5A5A5A5A) $fatal(1, "FAIL: EX_ReadData1 not updated after EX_Stall deasserted");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

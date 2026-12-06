`timescale 1ns / 1ps

module tb_IDEX_Stage;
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

    // Task to initialize all ID inputs to known values
    task automatic init_id_inputs();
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

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
    endtask

    // Task to check all outputs are zero
    task automatic check_all_outputs_zero(string test_name);
        if (EX_Link !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: %s - EX_Link not zero", test_name);
        if (EX_ALUSrcImm !== 1'b0)     $fatal(1, "[REQ_RESET] FAIL: %s - EX_ALUSrcImm not zero", test_name);
        if (EX_ALUOp !== 5'h00)        $fatal(1, "[REQ_RESET] FAIL: %s - EX_ALUOp not zero", test_name);
        if (EX_Movn !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: %s - EX_Movn not zero", test_name);
        if (EX_Movz !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: %s - EX_Movz not zero", test_name);
        if (EX_LLSC !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: %s - EX_LLSC not zero", test_name);
        if (EX_MemRead !== 1'b0)       $fatal(1, "[REQ_RESET] FAIL: %s - EX_MemRead not zero", test_name);
        if (EX_MemWrite !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: %s - EX_MemWrite not zero", test_name);
        if (EX_MemByte !== 1'b0)       $fatal(1, "[REQ_RESET] FAIL: %s - EX_MemByte not zero", test_name);
        if (EX_MemHalf !== 1'b0)       $fatal(1, "[REQ_RESET] FAIL: %s - EX_MemHalf not zero", test_name);
        if (EX_MemSignExtend !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: %s - EX_MemSignExtend not zero", test_name);
        if (EX_Left !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: %s - EX_Left not zero", test_name);
        if (EX_Right !== 1'b0)         $fatal(1, "[REQ_RESET] FAIL: %s - EX_Right not zero", test_name);
        if (EX_RegWrite !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: %s - EX_RegWrite not zero", test_name);
        if (EX_MemtoReg !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: %s - EX_MemtoReg not zero", test_name);
        if (EX_ReverseEndian !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: %s - EX_ReverseEndian not zero", test_name);
        if (EX_Rs !== 5'h00)           $fatal(1, "[REQ_RESET] FAIL: %s - EX_Rs not zero", test_name);
        if (EX_Rt !== 5'h00)           $fatal(1, "[REQ_RESET] FAIL: %s - EX_Rt not zero", test_name);
        if (EX_WantRsByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: %s - EX_WantRsByEX not zero", test_name);
        if (EX_NeedRsByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: %s - EX_NeedRsByEX not zero", test_name);
        if (EX_WantRtByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: %s - EX_WantRtByEX not zero", test_name);
        if (EX_NeedRtByEX !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: %s - EX_NeedRtByEX not zero", test_name);
        if (EX_KernelMode !== 1'b0)    $fatal(1, "[REQ_RESET] FAIL: %s - EX_KernelMode not zero", test_name);
        if (EX_RestartPC !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: %s - EX_RestartPC not zero", test_name);
        if (EX_IsBDS !== 1'b0)         $fatal(1, "[REQ_RESET] FAIL: %s - EX_IsBDS not zero", test_name);
        if (EX_Trap !== 1'b0)          $fatal(1, "[REQ_RESET] FAIL: %s - EX_Trap not zero", test_name);
        if (EX_TrapCond !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: %s - EX_TrapCond not zero", test_name);
        if (EX_EX_CanErr !== 1'b0)     $fatal(1, "[REQ_RESET] FAIL: %s - EX_EX_CanErr not zero", test_name);
        if (EX_M_CanErr !== 1'b0)      $fatal(1, "[REQ_RESET] FAIL: %s - EX_M_CanErr not zero", test_name);
        if (EX_ReadData1 !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: %s - EX_ReadData1 not zero", test_name);
        if (EX_ReadData2 !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: %s - EX_ReadData2 not zero", test_name);
        if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_RESET] FAIL: %s - EX_SignExtImm not zero", test_name);
        if (EX_Rd !== 5'h00)           $fatal(1, "[REQ_RESET] FAIL: %s - EX_Rd not zero", test_name);
        if (EX_Shamt !== 5'h00)        $fatal(1, "[REQ_RESET] FAIL: %s - EX_Shamt not zero", test_name);
    endtask

    // Task to set random non-zero values on all ID inputs
    task automatic set_random_id_inputs();
        ID_Flush        = 1'b1;
        ID_Stall        = 1'b1;
        EX_Stall        = 1'b1;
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
        ID_Rs           = 5'h1F;
        ID_Rt           = 5'h1E;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        ID_KernelMode   = 1'b1;
        ID_RestartPC    = 32'hFFFFFFFF;
        ID_IsBDS        = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_ReadData1    = 32'hAAAAAAAA;
        ID_ReadData2    = 32'h55555555;
        ID_SignExtImm   = 17'h1FFFF;
    endtask

    // Task to check that outputs match current ID inputs (normal pass-through)
    task automatic check_outputs_match_id(string test_name);
        if (EX_Link !== ID_Link)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Link mismatch", test_name);
        if (EX_ALUSrcImm !== ID_ALUSrcImm)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_ALUSrcImm mismatch", test_name);
        if (EX_ALUOp !== ID_ALUOp)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_ALUOp mismatch", test_name);
        if (EX_Movn !== ID_Movn)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Movn mismatch", test_name);
        if (EX_Movz !== ID_Movz)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Movz mismatch", test_name);
        if (EX_LLSC !== ID_LLSC)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_LLSC mismatch", test_name);
        if (EX_MemRead !== ID_MemRead)           $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_MemRead mismatch", test_name);
        if (EX_MemWrite !== ID_MemWrite)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_MemWrite mismatch", test_name);
        if (EX_MemByte !== ID_MemByte)           $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_MemByte mismatch", test_name);
        if (EX_MemHalf !== ID_MemHalf)           $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_MemHalf mismatch", test_name);
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_MemSignExtend mismatch", test_name);
        if (EX_Left !== ID_Left)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Left mismatch", test_name);
        if (EX_Right !== ID_Right)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Right mismatch", test_name);
        if (EX_RegWrite !== ID_RegWrite)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_RegWrite mismatch", test_name);
        if (EX_MemtoReg !== ID_MemtoReg)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_MemtoReg mismatch", test_name);
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_ReverseEndian mismatch", test_name);
        if (EX_Rs !== ID_Rs)                     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Rs mismatch", test_name);
        if (EX_Rt !== ID_Rt)                     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Rt mismatch", test_name);
        if (EX_WantRsByEX !== ID_WantRsByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_WantRsByEX mismatch", test_name);
        if (EX_NeedRsByEX !== ID_NeedRsByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_NeedRsByEX mismatch", test_name);
        if (EX_WantRtByEX !== ID_WantRtByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_WantRtByEX mismatch", test_name);
        if (EX_NeedRtByEX !== ID_NeedRtByEX)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_NeedRtByEX mismatch", test_name);
        if (EX_KernelMode !== ID_KernelMode)     $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_KernelMode mismatch", test_name);
        if (EX_RestartPC !== ID_RestartPC)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_RestartPC mismatch", test_name);
        if (EX_IsBDS !== ID_IsBDS)               $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_IsBDS mismatch", test_name);
        if (EX_Trap !== ID_Trap)                 $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_Trap mismatch", test_name);
        if (EX_TrapCond !== ID_TrapCond)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_TrapCond mismatch", test_name);
        if (EX_EX_CanErr !== ID_EX_CanErr)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_EX_CanErr mismatch", test_name);
        if (EX_M_CanErr !== ID_M_CanErr)         $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_M_CanErr mismatch", test_name);
        if (EX_ReadData1 !== ID_ReadData1)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_ReadData1 mismatch", test_name);
        if (EX_ReadData2 !== ID_ReadData2)       $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: %s - EX_ReadData2 mismatch", test_name);
    endtask

    // Task to check that specific control signals are zero (for ID_Stall/Flush)
    task automatic check_control_signals_zero(string test_name);
        if (EX_ALUOp !== 5'h00)        $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_ALUOp not zero", test_name);
        if (EX_MemRead !== 1'b0)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_MemRead not zero", test_name);
        if (EX_MemWrite !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_MemWrite not zero", test_name);
        if (EX_RegWrite !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_RegWrite not zero", test_name);
        if (EX_Trap !== 1'b0)          $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Trap not zero", test_name);
        if (EX_TrapCond !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_TrapCond not zero", test_name);
        if (EX_EX_CanErr !== 1'b0)     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_EX_CanErr not zero", test_name);
        if (EX_M_CanErr !== 1'b0)      $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_M_CanErr not zero", test_name);
        if (EX_WantRsByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_WantRsByEX not zero", test_name);
        if (EX_NeedRsByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_NeedRsByEX not zero", test_name);
        if (EX_WantRtByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_WantRtByEX not zero", test_name);
        if (EX_NeedRtByEX !== 1'b0)    $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_NeedRtByEX not zero", test_name);
    endtask

    // Task to check that non-control signals still pass through during ID_Stall/Flush
    task automatic check_non_control_signals_pass(string test_name);
        if (EX_Link !== ID_Link)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Link mismatch", test_name);
        if (EX_ALUSrcImm !== ID_ALUSrcImm)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_ALUSrcImm mismatch", test_name);
        if (EX_Movn !== ID_Movn)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Movn mismatch", test_name);
        if (EX_Movz !== ID_Movz)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Movz mismatch", test_name);
        if (EX_LLSC !== ID_LLSC)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_LLSC mismatch", test_name);
        if (EX_MemByte !== ID_MemByte)           $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_MemByte mismatch", test_name);
        if (EX_MemHalf !== ID_MemHalf)           $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_MemHalf mismatch", test_name);
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_MemSignExtend mismatch", test_name);
        if (EX_Left !== ID_Left)                 $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Left mismatch", test_name);
        if (EX_Right !== ID_Right)               $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Right mismatch", test_name);
        if (EX_MemtoReg !== ID_MemtoReg)         $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_MemtoReg mismatch", test_name);
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_ReverseEndian mismatch", test_name);
        if (EX_Rs !== ID_Rs)                     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Rs mismatch", test_name);
        if (EX_Rt !== ID_Rt)                     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_Rt mismatch", test_name);
        if (EX_KernelMode !== ID_KernelMode)     $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_KernelMode mismatch", test_name);
        if (EX_RestartPC !== ID_RestartPC)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_RestartPC mismatch", test_name);
        if (EX_IsBDS !== ID_IsBDS)               $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_IsBDS mismatch", test_name);
        if (EX_ReadData1 !== ID_ReadData1)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_ReadData1 mismatch", test_name);
        if (EX_ReadData2 !== ID_ReadData2)       $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: %s - EX_ReadData2 mismatch", test_name);
    endtask

    // Function to compute expected sign-extended value
    function automatic [31:0] compute_sign_extend(input [16:0] imm);
        if (imm[16])
            compute_sign_extend = {15'h7FFF, imm};
        else
            compute_sign_extend = {15'h0000, imm};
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
        clock = 1'b0;
        reset = 1'b1;
        init_id_inputs();

        // Apply reset and check
        @(posedge clock);
        @(negedge clock); // sample after posedge
        check_all_outputs_zero("reset_active");
        reset = 1'b0;

        // ------------------------------------------------------------
        // [REQ_RESET] reset_with_stall
        // ------------------------------------------------------------
        set_random_id_inputs();
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(negedge clock);
        reset = 1'b1;
        @(posedge clock);
        @(negedge clock);
        check_all_outputs_zero("reset_with_stall");
        reset = 1'b0;

        // ------------------------------------------------------------
        // [REQ_RESET] reset_with_flush
        // ------------------------------------------------------------
        set_random_id_inputs();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b1;
        @(negedge clock);
        reset = 1'b1;
        @(posedge clock);
        @(negedge clock);
        check_all_outputs_zero("reset_with_flush");
        reset = 1'b0;

        // ------------------------------------------------------------
        // [REQ_NORMAL_PASS_THROUGH] normal_operation
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Link = 1'b1;
        ID_RegDst = 1'b1;
        ID_ALUSrcImm = 1'b1;
        ID_ALUOp = 5'h0A;
        ID_Movn = 1'b1;
        ID_Movz = 1'b0;
        ID_LLSC = 1'b1;
        ID_MemRead = 1'b1;
        ID_MemWrite = 1'b0;
        ID_MemByte = 1'b1;
        ID_MemHalf = 1'b0;
        ID_MemSignExtend = 1'b1;
        ID_Left = 1'b0;
        ID_Right = 1'b1;
        ID_RegWrite = 1'b1;
        ID_MemtoReg = 1'b0;
        ID_ReverseEndian = 1'b1;
        ID_Rs = 5'h03;
        ID_Rt = 5'h07;
        ID_WantRsByEX = 1'b1;
        ID_NeedRsByEX = 1'b0;
        ID_WantRtByEX = 1'b0;
        ID_NeedRtByEX = 1'b1;
        ID_KernelMode = 1'b1;
        ID_RestartPC = 32'hDEADBEEF;
        ID_IsBDS = 1'b1;
        ID_Trap = 1'b0;
        ID_TrapCond = 1'b1;
        ID_EX_CanErr = 1'b0;
        ID_M_CanErr = 1'b1;
        ID_ReadData1 = 32'h12345678;
        ID_ReadData2 = 32'h9ABCDEF0;
        ID_SignExtImm = 17'h0AAAA;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_outputs_match_id("normal_operation");
        // Check sign extension
        if (EX_SignExtImm !== compute_sign_extend(ID_SignExtImm))
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: normal_operation - EX_SignExtImm mismatch");
        // Check link reg dst
        if (EX_LinkRegDst !== compute_link_reg_dst(ID_Link, ID_RegDst))
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: normal_operation - EX_LinkRegDst mismatch");
        // Check extracted fields
        if (EX_Rd !== EX_SignExtImm[15:11])
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: normal_operation - EX_Rd mismatch");
        if (EX_Shamt !== EX_SignExtImm[10:6])
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: normal_operation - EX_Shamt mismatch");

        // ------------------------------------------------------------
        // [REQ_NORMAL_PASS_THROUGH] normal_with_data
        // ------------------------------------------------------------
        init_id_inputs();
        ID_ReadData1 = 32'hFFFFFFFF;
        ID_ReadData2 = 32'h00000000;
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ReadData1 !== 32'hFFFFFFFF)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_data - EX_ReadData1 mismatch");
        if (EX_ReadData2 !== 32'h00000000)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_data - EX_ReadData2 mismatch");

        // ------------------------------------------------------------
        // [REQ_NORMAL_PASS_THROUGH] normal_with_control
        // ------------------------------------------------------------
        init_id_inputs();
        ID_ALUOp = 5'h1F;
        ID_MemRead = 1'b1;
        ID_MemWrite = 1'b1;
        ID_RegWrite = 1'b1;
        ID_Trap = 1'b1;
        ID_TrapCond = 1'b1;
        ID_EX_CanErr = 1'b1;
        ID_M_CanErr = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ALUOp !== 5'h1F)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_ALUOp mismatch");
        if (EX_MemRead !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_MemRead mismatch");
        if (EX_MemWrite !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_MemWrite mismatch");
        if (EX_RegWrite !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_RegWrite mismatch");
        if (EX_Trap !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_Trap mismatch");
        if (EX_TrapCond !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_TrapCond mismatch");
        if (EX_EX_CanErr !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_EX_CanErr mismatch");
        if (EX_M_CanErr !== 1'b1)
            $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: normal_with_control - EX_M_CanErr mismatch");

        // ------------------------------------------------------------
        // [REQ_EX_STALL] ex_stall_active
        // ------------------------------------------------------------
        init_id_inputs();
        // First, load a known state
        ID_Link = 1'b1;
        ID_ALUOp = 5'h0F;
        ID_ReadData1 = 32'hAAAAAAAA;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Now assert EX_Stall and change inputs
        EX_Stall = 1'b1;
        ID_Link = 1'b0;
        ID_ALUOp = 5'h00;
        ID_ReadData1 = 32'h55555555;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Outputs should hold previous values
        if (EX_Link !== 1'b1)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_active - EX_Link should hold");
        if (EX_ALUOp !== 5'h0F)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_active - EX_ALUOp should hold");
        if (EX_ReadData1 !== 32'hAAAAAAAA)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_active - EX_ReadData1 should hold");
        EX_Stall = 1'b0;

        // ------------------------------------------------------------
        // [REQ_EX_STALL] ex_stall_with_id_stall
        // ------------------------------------------------------------
        init_id_inputs();
        ID_RegWrite = 1'b1;
        ID_ReadData2 = 32'hCAFEBABE;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1'b1;
        ID_Stall = 1'b1;
        ID_RegWrite = 1'b0;
        ID_ReadData2 = 32'h00000000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_RegWrite !== 1'b1)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_with_id_stall - EX_RegWrite should hold");
        if (EX_ReadData2 !== 32'hCAFEBABE)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_with_id_stall - EX_ReadData2 should hold");
        EX_Stall = 1'b0;
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // [REQ_EX_STALL] ex_stall_with_flush
        // ------------------------------------------------------------
        init_id_inputs();
        ID_MemRead = 1'b1;
        ID_RestartPC = 32'h11111111;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1'b1;
        ID_Flush = 1'b1;
        ID_MemRead = 1'b0;
        ID_RestartPC = 32'h22222222;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_MemRead !== 1'b1)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_with_flush - EX_MemRead should hold");
        if (EX_RestartPC !== 32'h11111111)
            $fatal(1, "[REQ_EX_STALL] FAIL: ex_stall_with_flush - EX_RestartPC should hold");
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // [REQ_EX_STALL] stall_with_changed_operand
        // ------------------------------------------------------------
        init_id_inputs();
        ID_ReadData1 = 32'h12345678;
        ID_ReadData2 = 32'h87654321;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1'b1;
        ID_ReadData1 = 32'hFFFFFFFF;
        ID_ReadData2 = 32'h00000000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ReadData1 !== 32'h12345678)
            $fatal(1, "[REQ_EX_STALL] FAIL: stall_with_changed_operand - EX_ReadData1 should hold");
        if (EX_ReadData2 !== 32'h87654321)
            $fatal(1, "[REQ_EX_STALL] FAIL: stall_with_changed_operand - EX_ReadData2 should hold");
        EX_Stall = 1'b0;

        // ------------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] id_stall_active
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Stall = 1'b1;
        ID_ALUOp = 5'h1F;
        ID_MemRead = 1'b1;
        ID_MemWrite = 1'b1;
        ID_RegWrite = 1'b1;
        ID_Trap = 1'b1;
        ID_TrapCond = 1'b1;
        ID_EX_CanErr = 1'b1;
        ID_M_CanErr = 1'b1;
        ID_WantRsByEX = 1'b1;
        ID_NeedRsByEX = 1'b1;
        ID_WantRtByEX = 1'b1;
        ID_NeedRtByEX = 1'b1;
        ID_Link = 1'b1;
        ID_ReadData1 = 32'hDEADBEEF;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_control_signals_zero("id_stall_active");
        check_non_control_signals_pass("id_stall_active");
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] id_flush_active
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Flush = 1'b1;
        ID_ALUOp = 5'h0A;
        ID_MemRead = 1'b1;
        ID_MemWrite = 1'b0;
        ID_RegWrite = 1'b1;
        ID_Trap = 1'b0;
        ID_TrapCond = 1'b1;
        ID_EX_CanErr = 1'b0;
        ID_M_CanErr = 1'b1;
        ID_WantRsByEX = 1'b0;
        ID_NeedRsByEX = 1'b1;
        ID_WantRtByEX = 1'b1;
        ID_NeedRtByEX = 1'b0;
        ID_Link = 1'b0;
        ID_ReadData2 = 32'hCAFEBABE;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_control_signals_zero("id_flush_active");
        check_non_control_signals_pass("id_flush_active");
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Stall = 1'b1;
        ID_ALUOp = 5'h1F;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ALUOp !== 5'h00)
            $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: id_stall_with_aluop - EX_ALUOp not zero");
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Flush = 1'b1;
        ID_MemRead = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_MemRead !== 1'b0)
            $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: id_flush_with_memread - EX_MemRead not zero");
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] stall_with_register_write
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Stall = 1'b1;
        ID_RegWrite = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: stall_with_register_write - EX_RegWrite not zero");
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Flush = 1'b1;
        ID_MemWrite = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: flush_with_memory_write - EX_MemWrite not zero");
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // [REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate
        // ------------------------------------------------------------
        init_id_inputs();
        ID_SignExtImm = 17'h00055;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00000055)
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: positive_immediate - expected 0x00000055, got 0x%h", EX_SignExtImm);

        // ------------------------------------------------------------
        // [REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate
        // ------------------------------------------------------------
        init_id_inputs();
        ID_SignExtImm = 17'h1FFAA;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'hFFFFFFAA)
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: negative_immediate - expected 0xFFFFFFAA, got 0x%h", EX_SignExtImm);

        // ------------------------------------------------------------
        // [REQ_SIGN_EXTEND_IMMEDIATE] zero_immediate
        // ------------------------------------------------------------
        init_id_inputs();
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00000000)
            $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: zero_immediate - expected 0x00000000, got 0x%h", EX_SignExtImm);

        // ------------------------------------------------------------
        // [REQ_LINK_REG_DST] link_operation
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Link = 1'b1;
        ID_RegDst = 1'b0;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b10)
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: link_operation - expected 2'b10, got %b", EX_LinkRegDst);

        // ------------------------------------------------------------
        // [REQ_LINK_REG_DST] rd_destination
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Link = 1'b0;
        ID_RegDst = 1'b1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b01)
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: rd_destination - expected 2'b01, got %b", EX_LinkRegDst);

        // ------------------------------------------------------------
        // [REQ_LINK_REG_DST] rt_destination
        // ------------------------------------------------------------
        init_id_inputs();
        ID_Link = 1'b0;
        ID_RegDst = 1'b0;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b00)
            $fatal(1, "[REQ_LINK_REG_DST] FAIL: rt_destination - expected 2'b00, got %b", EX_LinkRegDst);

        // ------------------------------------------------------------
        // [REQ_EXTRACT_FIELDS] rd_field_nonzero
        // ------------------------------------------------------------
        init_id_inputs();
        ID_SignExtImm = 17'h0F8C0; // bits[15:11] = 0x1E, bits[10:6] = 0x06
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'h1E)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: rd_field_nonzero - expected 0x1E, got 0x%h", EX_Rd);
        if (EX_Shamt !== 5'h06)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: rd_field_nonzero - EX_Shamt expected 0x06, got 0x%h", EX_Shamt);

        // ------------------------------------------------------------
        // [REQ_EXTRACT_FIELDS] shamt_field_nonzero
        // ------------------------------------------------------------
        init_id_inputs();
        ID_SignExtImm = 17'h00420; // bits[15:11] = 0x00, bits[10:6] = 0x10
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'h00)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: shamt_field_nonzero - EX_Rd expected 0x00, got 0x%h", EX_Rd);
        if (EX_Shamt !== 5'h10)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: shamt_field_nonzero - EX_Shamt expected 0x10, got 0x%h", EX_Shamt);

        // ------------------------------------------------------------
        // [REQ_EXTRACT_FIELDS] both_fields_zero
        // ------------------------------------------------------------
        init_id_inputs();
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'h00)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: both_fields_zero - EX_Rd expected 0x00, got 0x%h", EX_Rd);
        if (EX_Shamt !== 5'h00)
            $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: both_fields_zero - EX_Shamt expected 0x00, got 0x%h", EX_Shamt);

        // ------------------------------------------------------------
        // Additional corner: EX_Stall overrides ID_Stall/Flush
        // ------------------------------------------------------------
        init_id_inputs();
        ID_RegWrite = 1'b1;
        ID_ALUOp = 5'h1F;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1'b1;
        ID_Stall = 1'b1;
        ID_Flush = 1'b1;
        ID_RegWrite = 1'b0;
        ID_ALUOp = 5'h00;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_RegWrite !== 1'b1)
            $fatal(1, "[REQ_EX_STALL] FAIL: EX_Stall override - EX_RegWrite should hold");
        if (EX_ALUOp !== 5'h1F)
            $fatal(1, "[REQ_EX_STALL] FAIL: EX_Stall override - EX_ALUOp should hold");
        EX_Stall = 1'b0;
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

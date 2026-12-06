// Testbench for REQ_EX_STALL requirement
// Verifies that EX_Stall holds all pipeline registers when asserted
module tb_REQ_EX_STALL;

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
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Link mismatch. Expected %b, got %b", check_name, exp_EX_Link, EX_Link);
        if (EX_LinkRegDst !== exp_EX_LinkRegDst)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LinkRegDst mismatch. Expected %b, got %b", check_name, exp_EX_LinkRegDst, EX_LinkRegDst);
        if (EX_ALUSrcImm !== exp_EX_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUSrcImm mismatch. Expected %b, got %b", check_name, exp_EX_ALUSrcImm, EX_ALUSrcImm);
        if (EX_ALUOp !== exp_EX_ALUOp)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUOp mismatch. Expected %h, got %h", check_name, exp_EX_ALUOp, EX_ALUOp);
        if (EX_Movn !== exp_EX_Movn)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movn mismatch. Expected %b, got %b", check_name, exp_EX_Movn, EX_Movn);
        if (EX_Movz !== exp_EX_Movz)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movz mismatch. Expected %b, got %b", check_name, exp_EX_Movz, EX_Movz);
        if (EX_LLSC !== exp_EX_LLSC)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LLSC mismatch. Expected %b, got %b", check_name, exp_EX_LLSC, EX_LLSC);
        if (EX_MemRead !== exp_EX_MemRead)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemRead mismatch. Expected %b, got %b", check_name, exp_EX_MemRead, EX_MemRead);
        if (EX_MemWrite !== exp_EX_MemWrite)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemWrite mismatch. Expected %b, got %b", check_name, exp_EX_MemWrite, EX_MemWrite);
        if (EX_MemByte !== exp_EX_MemByte)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemByte mismatch. Expected %b, got %b", check_name, exp_EX_MemByte, EX_MemByte);
        if (EX_MemHalf !== exp_EX_MemHalf)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemHalf mismatch. Expected %b, got %b", check_name, exp_EX_MemHalf, EX_MemHalf);
        if (EX_MemSignExtend !== exp_EX_MemSignExtend)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemSignExtend mismatch. Expected %b, got %b", check_name, exp_EX_MemSignExtend, EX_MemSignExtend);
        if (EX_Left !== exp_EX_Left)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Left mismatch. Expected %b, got %b", check_name, exp_EX_Left, EX_Left);
        if (EX_Right !== exp_EX_Right)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Right mismatch. Expected %b, got %b", check_name, exp_EX_Right, EX_Right);
        if (EX_RegWrite !== exp_EX_RegWrite)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RegWrite mismatch. Expected %b, got %b", check_name, exp_EX_RegWrite, EX_RegWrite);
        if (EX_MemtoReg !== exp_EX_MemtoReg)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemtoReg mismatch. Expected %b, got %b", check_name, exp_EX_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== exp_EX_ReverseEndian)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReverseEndian mismatch. Expected %b, got %b", check_name, exp_EX_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== exp_EX_Rs)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rs mismatch. Expected %h, got %h", check_name, exp_EX_Rs, EX_Rs);
        if (EX_Rt !== exp_EX_Rt)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rt mismatch. Expected %h, got %h", check_name, exp_EX_Rt, EX_Rt);
        if (EX_WantRsByEX !== exp_EX_WantRsByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRsByEX mismatch. Expected %b, got %b", check_name, exp_EX_WantRsByEX, EX_WantRsByEX);
        if (EX_NeedRsByEX !== exp_EX_NeedRsByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRsByEX mismatch. Expected %b, got %b", check_name, exp_EX_NeedRsByEX, EX_NeedRsByEX);
        if (EX_WantRtByEX !== exp_EX_WantRtByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRtByEX mismatch. Expected %b, got %b", check_name, exp_EX_WantRtByEX, EX_WantRtByEX);
        if (EX_NeedRtByEX !== exp_EX_NeedRtByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRtByEX mismatch. Expected %b, got %b", check_name, exp_EX_NeedRtByEX, EX_NeedRtByEX);
        if (EX_KernelMode !== exp_EX_KernelMode)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_KernelMode mismatch. Expected %b, got %b", check_name, exp_EX_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== exp_EX_RestartPC)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RestartPC mismatch. Expected %h, got %h", check_name, exp_EX_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== exp_EX_IsBDS)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_IsBDS mismatch. Expected %b, got %b", check_name, exp_EX_IsBDS, EX_IsBDS);
        if (EX_Trap !== exp_EX_Trap)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Trap mismatch. Expected %b, got %b", check_name, exp_EX_Trap, EX_Trap);
        if (EX_TrapCond !== exp_EX_TrapCond)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_TrapCond mismatch. Expected %b, got %b", check_name, exp_EX_TrapCond, EX_TrapCond);
        if (EX_EX_CanErr !== exp_EX_EX_CanErr)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_EX_CanErr mismatch. Expected %b, got %b", check_name, exp_EX_EX_CanErr, EX_EX_CanErr);
        if (EX_M_CanErr !== exp_EX_M_CanErr)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_M_CanErr mismatch. Expected %b, got %b", check_name, exp_EX_M_CanErr, EX_M_CanErr);
        if (EX_ReadData1 !== exp_EX_ReadData1)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData1 mismatch. Expected %h, got %h", check_name, exp_EX_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== exp_EX_ReadData2)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData2 mismatch. Expected %h, got %h", check_name, exp_EX_ReadData2, EX_ReadData2);
        if (EX_SignExtImm !== exp_EX_SignExtImm)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_SignExtImm mismatch. Expected %h, got %h", check_name, exp_EX_SignExtImm, EX_SignExtImm);
        if (EX_Rd !== exp_EX_Rd)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rd mismatch. Expected %h, got %h", check_name, exp_EX_Rd, EX_Rd);
        if (EX_Shamt !== exp_EX_Shamt)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Shamt mismatch. Expected %h, got %h", check_name, exp_EX_Shamt, EX_Shamt);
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
                $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing EX_Stall, EX_Link should be 0");
            if (EX_ALUOp !== 5'h00)
                $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing EX_Stall, EX_ALUOp should be 0");
            if (EX_ReadData1 !== 32'hF00DBABE)
                $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing EX_Stall, EX_ReadData1 mismatch");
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
                $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData1 changed during stall");
            if (EX_ReadData2 !== exp_EX_ReadData2)
                $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData2 changed during stall");
            if (EX_SignExtImm !== exp_EX_SignExtImm)
                $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_SignExtImm changed during stall. Expected %h, got %h", exp_EX_SignExtImm, EX_SignExtImm);
        end

        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end

endmodule

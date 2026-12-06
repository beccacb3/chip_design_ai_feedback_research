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

    // Task to initialize all ID inputs to known values
    task automatic init_id_inputs();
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

    // Task to apply a specific set of ID input values (pattern A)
    task automatic set_pattern_a();
        ID_Link          = 1'b1;
        ID_RegDst        = 1'b1;
        ID_ALUSrcImm     = 1'b1;
        ID_ALUOp         = 5'h0A;
        ID_Movn          = 1'b1;
        ID_Movz          = 1'b0;
        ID_LLSC          = 1'b1;
        ID_MemRead       = 1'b1;
        ID_MemWrite      = 1'b0;
        ID_MemByte       = 1'b1;
        ID_MemHalf       = 1'b0;
        ID_MemSignExtend = 1'b1;
        ID_Left          = 1'b1;
        ID_Right         = 1'b0;
        ID_RegWrite      = 1'b1;
        ID_MemtoReg      = 1'b1;
        ID_ReverseEndian = 1'b0;
        ID_Rs            = 5'h03;
        ID_Rt            = 5'h07;
        ID_WantRsByEX    = 1'b1;
        ID_NeedRsByEX    = 1'b0;
        ID_WantRtByEX    = 1'b1;
        ID_NeedRtByEX    = 1'b0;
        ID_KernelMode    = 1'b1;
        ID_RestartPC     = 32'hDEADBEEF;
        ID_IsBDS         = 1'b1;
        ID_Trap          = 1'b0;
        ID_TrapCond      = 1'b1;
        ID_EX_CanErr     = 1'b1;
        ID_M_CanErr      = 1'b0;
        ID_ReadData1     = 32'hAAAA5555;
        ID_ReadData2     = 32'h5555AAAA;
        ID_SignExtImm    = 17'h0AAAA;
    endtask

    // Task to apply a different set of ID input values (pattern B)
    task automatic set_pattern_b();
        ID_Link          = 1'b0;
        ID_RegDst        = 1'b0;
        ID_ALUSrcImm     = 1'b0;
        ID_ALUOp         = 5'h15;
        ID_Movn          = 1'b0;
        ID_Movz          = 1'b1;
        ID_LLSC          = 1'b0;
        ID_MemRead       = 1'b0;
        ID_MemWrite      = 1'b1;
        ID_MemByte       = 1'b0;
        ID_MemHalf       = 1'b1;
        ID_MemSignExtend = 1'b0;
        ID_Left          = 1'b0;
        ID_Right         = 1'b1;
        ID_RegWrite      = 1'b0;
        ID_MemtoReg      = 1'b0;
        ID_ReverseEndian = 1'b1;
        ID_Rs            = 5'h1F;
        ID_Rt            = 5'h10;
        ID_WantRsByEX    = 1'b0;
        ID_NeedRsByEX    = 1'b1;
        ID_WantRtByEX    = 1'b0;
        ID_NeedRtByEX    = 1'b1;
        ID_KernelMode    = 1'b0;
        ID_RestartPC     = 32'h12345678;
        ID_IsBDS         = 1'b0;
        ID_Trap          = 1'b1;
        ID_TrapCond      = 1'b0;
        ID_EX_CanErr     = 1'b0;
        ID_M_CanErr      = 1'b1;
        ID_ReadData1     = 32'hF0F0F0F0;
        ID_ReadData2     = 32'h0F0F0F0F;
        ID_SignExtImm    = 17'h15555;
    endtask

    // Task to capture all EX outputs into a reference structure
    task automatic capture_ex_outputs(
        output logic        cap_Link,
        output logic [1:0]  cap_LinkRegDst,
        output logic        cap_ALUSrcImm,
        output logic [4:0]  cap_ALUOp,
        output logic        cap_Movn,
        output logic        cap_Movz,
        output logic        cap_LLSC,
        output logic        cap_MemRead,
        output logic        cap_MemWrite,
        output logic        cap_MemByte,
        output logic        cap_MemHalf,
        output logic        cap_MemSignExtend,
        output logic        cap_Left,
        output logic        cap_Right,
        output logic        cap_RegWrite,
        output logic        cap_MemtoReg,
        output logic        cap_ReverseEndian,
        output logic [4:0]  cap_Rs,
        output logic [4:0]  cap_Rt,
        output logic        cap_WantRsByEX,
        output logic        cap_NeedRsByEX,
        output logic        cap_WantRtByEX,
        output logic        cap_NeedRtByEX,
        output logic        cap_KernelMode,
        output logic [31:0] cap_RestartPC,
        output logic        cap_IsBDS,
        output logic        cap_Trap,
        output logic        cap_TrapCond,
        output logic        cap_EX_CanErr,
        output logic        cap_M_CanErr,
        output logic [31:0] cap_ReadData1,
        output logic [31:0] cap_ReadData2,
        output logic [31:0] cap_SignExtImm,
        output logic [4:0]  cap_Rd,
        output logic [4:0]  cap_Shamt
    );
        cap_Link          = EX_Link;
        cap_LinkRegDst    = EX_LinkRegDst;
        cap_ALUSrcImm     = EX_ALUSrcImm;
        cap_ALUOp         = EX_ALUOp;
        cap_Movn          = EX_Movn;
        cap_Movz          = EX_Movz;
        cap_LLSC          = EX_LLSC;
        cap_MemRead       = EX_MemRead;
        cap_MemWrite      = EX_MemWrite;
        cap_MemByte       = EX_MemByte;
        cap_MemHalf       = EX_MemHalf;
        cap_MemSignExtend = EX_MemSignExtend;
        cap_Left          = EX_Left;
        cap_Right         = EX_Right;
        cap_RegWrite      = EX_RegWrite;
        cap_MemtoReg      = EX_MemtoReg;
        cap_ReverseEndian = EX_ReverseEndian;
        cap_Rs            = EX_Rs;
        cap_Rt            = EX_Rt;
        cap_WantRsByEX    = EX_WantRsByEX;
        cap_NeedRsByEX    = EX_NeedRsByEX;
        cap_WantRtByEX    = EX_WantRtByEX;
        cap_NeedRtByEX    = EX_NeedRtByEX;
        cap_KernelMode    = EX_KernelMode;
        cap_RestartPC     = EX_RestartPC;
        cap_IsBDS         = EX_IsBDS;
        cap_Trap          = EX_Trap;
        cap_TrapCond      = EX_TrapCond;
        cap_EX_CanErr     = EX_EX_CanErr;
        cap_M_CanErr      = EX_M_CanErr;
        cap_ReadData1     = EX_ReadData1;
        cap_ReadData2     = EX_ReadData2;
        cap_SignExtImm    = EX_SignExtImm;
        cap_Rd            = EX_Rd;
        cap_Shamt         = EX_Shamt;
    endtask

    // Task to compare captured outputs against current EX outputs
    task automatic check_ex_outputs_unchanged(
        input logic        ref_Link,
        input logic [1:0]  ref_LinkRegDst,
        input logic        ref_ALUSrcImm,
        input logic [4:0]  ref_ALUOp,
        input logic        ref_Movn,
        input logic        ref_Movz,
        input logic        ref_LLSC,
        input logic        ref_MemRead,
        input logic        ref_MemWrite,
        input logic        ref_MemByte,
        input logic        ref_MemHalf,
        input logic        ref_MemSignExtend,
        input logic        ref_Left,
        input logic        ref_Right,
        input logic        ref_RegWrite,
        input logic        ref_MemtoReg,
        input logic        ref_ReverseEndian,
        input logic [4:0]  ref_Rs,
        input logic [4:0]  ref_Rt,
        input logic        ref_WantRsByEX,
        input logic        ref_NeedRsByEX,
        input logic        ref_WantRtByEX,
        input logic        ref_NeedRtByEX,
        input logic        ref_KernelMode,
        input logic [31:0] ref_RestartPC,
        input logic        ref_IsBDS,
        input logic        ref_Trap,
        input logic        ref_TrapCond,
        input logic        ref_EX_CanErr,
        input logic        ref_M_CanErr,
        input logic [31:0] ref_ReadData1,
        input logic [31:0] ref_ReadData2,
        input logic [31:0] ref_SignExtImm,
        input logic [4:0]  ref_Rd,
        input logic [4:0]  ref_Shamt,
        input string        check_label
    );
        if (EX_Link !== ref_Link)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Link changed from %b to %b", check_label, ref_Link, EX_Link);
        if (EX_LinkRegDst !== ref_LinkRegDst)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LinkRegDst changed from %b to %b", check_label, ref_LinkRegDst, EX_LinkRegDst);
        if (EX_ALUSrcImm !== ref_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUSrcImm changed from %b to %b", check_label, ref_ALUSrcImm, EX_ALUSrcImm);
        if (EX_ALUOp !== ref_ALUOp)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUOp changed from %h to %h", check_label, ref_ALUOp, EX_ALUOp);
        if (EX_Movn !== ref_Movn)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movn changed from %b to %b", check_label, ref_Movn, EX_Movn);
        if (EX_Movz !== ref_Movz)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movz changed from %b to %b", check_label, ref_Movz, EX_Movz);
        if (EX_LLSC !== ref_LLSC)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LLSC changed from %b to %b", check_label, ref_LLSC, EX_LLSC);
        if (EX_MemRead !== ref_MemRead)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemRead changed from %b to %b", check_label, ref_MemRead, EX_MemRead);
        if (EX_MemWrite !== ref_MemWrite)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemWrite changed from %b to %b", check_label, ref_MemWrite, EX_MemWrite);
        if (EX_MemByte !== ref_MemByte)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemByte changed from %b to %b", check_label, ref_MemByte, EX_MemByte);
        if (EX_MemHalf !== ref_MemHalf)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemHalf changed from %b to %b", check_label, ref_MemHalf, EX_MemHalf);
        if (EX_MemSignExtend !== ref_MemSignExtend)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemSignExtend changed from %b to %b", check_label, ref_MemSignExtend, EX_MemSignExtend);
        if (EX_Left !== ref_Left)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Left changed from %b to %b", check_label, ref_Left, EX_Left);
        if (EX_Right !== ref_Right)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Right changed from %b to %b", check_label, ref_Right, EX_Right);
        if (EX_RegWrite !== ref_RegWrite)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RegWrite changed from %b to %b", check_label, ref_RegWrite, EX_RegWrite);
        if (EX_MemtoReg !== ref_MemtoReg)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemtoReg changed from %b to %b", check_label, ref_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== ref_ReverseEndian)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReverseEndian changed from %b to %b", check_label, ref_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== ref_Rs)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rs changed from %h to %h", check_label, ref_Rs, EX_Rs);
        if (EX_Rt !== ref_Rt)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rt changed from %h to %h", check_label, ref_Rt, EX_Rt);
        if (EX_WantRsByEX !== ref_WantRsByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRsByEX changed from %b to %b", check_label, ref_WantRsByEX, EX_WantRsByEX);
        if (EX_NeedRsByEX !== ref_NeedRsByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRsByEX changed from %b to %b", check_label, ref_NeedRsByEX, EX_NeedRsByEX);
        if (EX_WantRtByEX !== ref_WantRtByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRtByEX changed from %b to %b", check_label, ref_WantRtByEX, EX_WantRtByEX);
        if (EX_NeedRtByEX !== ref_NeedRtByEX)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRtByEX changed from %b to %b", check_label, ref_NeedRtByEX, EX_NeedRtByEX);
        if (EX_KernelMode !== ref_KernelMode)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_KernelMode changed from %b to %b", check_label, ref_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== ref_RestartPC)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RestartPC changed from %h to %h", check_label, ref_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== ref_IsBDS)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_IsBDS changed from %b to %b", check_label, ref_IsBDS, EX_IsBDS);
        if (EX_Trap !== ref_Trap)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Trap changed from %b to %b", check_label, ref_Trap, EX_Trap);
        if (EX_TrapCond !== ref_TrapCond)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_TrapCond changed from %b to %b", check_label, ref_TrapCond, EX_TrapCond);
        if (EX_EX_CanErr !== ref_EX_CanErr)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_EX_CanErr changed from %b to %b", check_label, ref_EX_CanErr, EX_EX_CanErr);
        if (EX_M_CanErr !== ref_M_CanErr)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_M_CanErr changed from %b to %b", check_label, ref_M_CanErr, EX_M_CanErr);
        if (EX_ReadData1 !== ref_ReadData1)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData1 changed from %h to %h", check_label, ref_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== ref_ReadData2)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData2 changed from %h to %h", check_label, ref_ReadData2, EX_ReadData2);
        if (EX_SignExtImm !== ref_SignExtImm)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_SignExtImm changed from %h to %h", check_label, ref_SignExtImm, EX_SignExtImm);
        if (EX_Rd !== ref_Rd)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rd changed from %h to %h", check_label, ref_Rd, EX_Rd);
        if (EX_Shamt !== ref_Shamt)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Shamt changed from %h to %h", check_label, ref_Shamt, EX_Shamt);
    endtask

    // Task to apply reset and verify outputs are cleared
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        #1; // Small delay to allow outputs to settle
        reset = 1'b0;
    endtask

    // Variables to hold captured reference outputs
    logic        ref_Link;
    logic [1:0]  ref_LinkRegDst;
    logic        ref_ALUSrcImm;
    logic [4:0]  ref_ALUOp;
    logic        ref_Movn;
    logic        ref_Movz;
    logic        ref_LLSC;
    logic        ref_MemRead;
    logic        ref_MemWrite;
    logic        ref_MemByte;
    logic        ref_MemHalf;
    logic        ref_MemSignExtend;
    logic        ref_Left;
    logic        ref_Right;
    logic        ref_RegWrite;
    logic        ref_MemtoReg;
    logic        ref_ReverseEndian;
    logic [4:0]  ref_Rs;
    logic [4:0]  ref_Rt;
    logic        ref_WantRsByEX;
    logic        ref_NeedRsByEX;
    logic        ref_WantRtByEX;
    logic        ref_NeedRtByEX;
    logic        ref_KernelMode;
    logic [31:0] ref_RestartPC;
    logic        ref_IsBDS;
    logic        ref_Trap;
    logic        ref_TrapCond;
    logic        ref_EX_CanErr;
    logic        ref_M_CanErr;
    logic [31:0] ref_ReadData1;
    logic [31:0] ref_ReadData2;
    logic [31:0] ref_SignExtImm;
    logic [4:0]  ref_Rd;
    logic [4:0]  ref_Shamt;

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clock = 1'b0;
        init_id_inputs();
        reset = 1'b1;

        // Apply reset
        repeat(2) @(posedge clock);
        #1;
        reset = 1'b0;
        @(posedge clock);
        #1;

        // --------------------------------------------------------
        // Scenario 1: ex_stall_active
        // Description: Assert EX_Stall alone and verify all pipeline
        // registers hold their current values.
        // --------------------------------------------------------
        $display("Running scenario: ex_stall_active");

        // First, load pattern A into the pipeline (no stall)
        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture the outputs after pattern A is loaded
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Now change ID inputs to pattern B, but assert EX_Stall
        set_pattern_b();
        ID_Stall = 1'b0;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Check that EX outputs remain unchanged (still pattern A)
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "ex_stall_active"
        );

        // Release EX_Stall and verify pattern B propagates
        EX_Stall = 1'b0;
        @(posedge clock);
        #1;

        // Now outputs should reflect pattern B
        if (EX_Link !== 1'b0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing stall, EX_Link should be 0");
        if (EX_ReadData1 !== 32'hF0F0F0F0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing stall, EX_ReadData1 mismatch");
        if (EX_ReadData2 !== 32'h0F0F0F0F)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing stall, EX_ReadData2 mismatch");

        $display("Scenario ex_stall_active PASSED");

        // --------------------------------------------------------
        // Scenario 2: ex_stall_with_id_stall
        // Description: Assert both EX_Stall and ID_Stall simultaneously.
        // EX_Stall should still hold EX stage registers.
        // --------------------------------------------------------
        $display("Running scenario: ex_stall_with_id_stall");

        // Reset and load pattern A
        apply_reset();
        @(posedge clock);
        #1;

        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture pattern A outputs
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Change ID inputs to pattern B, assert both EX_Stall and ID_Stall
        set_pattern_b();
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // EX outputs should remain unchanged (pattern A)
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "ex_stall_with_id_stall"
        );

        // Release both stalls, pattern B should propagate
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        #1;

        if (EX_ReadData1 !== 32'hF0F0F0F0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_id_stall: After releasing stalls, EX_ReadData1 mismatch");
        if (EX_ReadData2 !== 32'h0F0F0F0F)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_id_stall: After releasing stalls, EX_ReadData2 mismatch");

        $display("Scenario ex_stall_with_id_stall PASSED");

        // --------------------------------------------------------
        // Scenario 3: ex_stall_with_flush
        // Description: Assert both EX_Stall and ID_Flush.
        // EX_Stall should prevent the flush from affecting EX stage registers.
        // --------------------------------------------------------
        $display("Running scenario: ex_stall_with_flush");

        // Reset and load pattern A
        apply_reset();
        @(posedge clock);
        #1;

        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture pattern A outputs
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Assert both EX_Stall and ID_Flush, change ID inputs
        set_pattern_b();
        ID_Stall = 1'b0;
        EX_Stall = 1'b1;
        ID_Flush = 1'b1;
        @(posedge clock);
        #1;

        // EX outputs should remain unchanged (pattern A) because EX_Stall prevents flush
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "ex_stall_with_flush"
        );

        // Release EX_Stall but keep ID_Flush; now flush should take effect
        EX_Stall = 1'b0;
        ID_Flush = 1'b1;
        @(posedge clock);
        #1;

        // After flush, all control outputs should be cleared
        if (EX_Link !== 1'b0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_Link should be 0");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_RegWrite should be 0");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_MemRead should be 0");
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_MemWrite should be 0");

        $display("Scenario ex_stall_with_flush PASSED");

        // --------------------------------------------------------
        // Scenario 4: stall_with_changed_operand
        // Description: Assert EX_Stall, change operand data on ID inputs,
        // verify EX stage registers hold original values.
        // --------------------------------------------------------
        $display("Running scenario: stall_with_changed_operand");

        // Reset and load pattern A
        apply_reset();
        @(posedge clock);
        #1;

        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture pattern A outputs
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Assert EX_Stall and change only operand data (keep control signals same as pattern A
        // but change ReadData1, ReadData2, SignExtImm)
        ID_ReadData1  = 32'hFFFFFFFF;
        ID_ReadData2  = 32'h00000000;
        ID_SignExtImm = 17'h1FFFF;
        ID_Stall      = 1'b0;
        EX_Stall      = 1'b1;
        ID_Flush      = 1'b0;
        @(posedge clock);
        #1;

        // EX outputs should remain unchanged (original pattern A values)
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "stall_with_changed_operand"
        );

        // Release EX_Stall, new operands should propagate
        EX_Stall = 1'b0;
        @(posedge clock);
        #1;

        if (EX_ReadData1 !== 32'hFFFFFFFF)
            $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: After releasing stall, EX_ReadData1 should be FFFFFFFF");
        if (EX_ReadData2 !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: After releasing stall, EX_ReadData2 should be 00000000");

        $display("Scenario stall_with_changed_operand PASSED");

        // --------------------------------------------------------
        // All scenarios passed
        // --------------------------------------------------------
        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end

endmodule

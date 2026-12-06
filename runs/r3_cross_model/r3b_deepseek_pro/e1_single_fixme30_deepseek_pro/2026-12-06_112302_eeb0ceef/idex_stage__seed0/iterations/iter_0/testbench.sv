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

    // Expected values tracking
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

    // Task to set all ID inputs to known values
    task set_id_inputs(
        input logic        link,
        input logic        regdst,
        input logic        alusrcimm,
        input logic [4:0]  aluop,
        input logic        movn,
        input logic        movz,
        input logic        llsc,
        input logic        memread,
        input logic        memwrite,
        input logic        membyte,
        input logic        memhalf,
        input logic        memsignextend,
        input logic        left,
        input logic        right,
        input logic        regwrite,
        input logic        memtoreg,
        input logic        reverseendian,
        input logic [4:0]  rs,
        input logic [4:0]  rt,
        input logic        wantrsbyex,
        input logic        needrsbyex,
        input logic        wantrtbyex,
        input logic        needrtbyex,
        input logic        kernelmode,
        input logic [31:0] restartpc,
        input logic        isbds,
        input logic        trap,
        input logic        trapcond,
        input logic        ex_canerr,
        input logic        m_canerr,
        input logic [31:0] readdata1,
        input logic [31:0] readdata2,
        input logic [16:0] signextimm
    );
    begin
        ID_Link          = link;
        ID_RegDst        = regdst;
        ID_ALUSrcImm     = alusrcimm;
        ID_ALUOp         = aluop;
        ID_Movn          = movn;
        ID_Movz          = movz;
        ID_LLSC          = llsc;
        ID_MemRead       = memread;
        ID_MemWrite      = memwrite;
        ID_MemByte       = membyte;
        ID_MemHalf       = memhalf;
        ID_MemSignExtend = memsignextend;
        ID_Left          = left;
        ID_Right         = right;
        ID_RegWrite      = regwrite;
        ID_MemtoReg      = memtoreg;
        ID_ReverseEndian = reverseendian;
        ID_Rs            = rs;
        ID_Rt            = rt;
        ID_WantRsByEX    = wantrsbyex;
        ID_NeedRsByEX    = needrsbyex;
        ID_WantRtByEX    = wantrtbyex;
        ID_NeedRtByEX    = needrtbyex;
        ID_KernelMode    = kernelmode;
        ID_RestartPC     = restartpc;
        ID_IsBDS         = isbds;
        ID_Trap          = trap;
        ID_TrapCond      = trapcond;
        ID_EX_CanErr     = ex_canerr;
        ID_M_CanErr      = m_canerr;
        ID_ReadData1     = readdata1;
        ID_ReadData2     = readdata2;
        ID_SignExtImm    = signextimm;
    end
    endtask

    // Task to compute expected EX outputs from ID inputs
    task compute_expected_outputs;
        // EX_LinkRegDst combinational logic
        if (ID_Link)
            exp_EX_LinkRegDst = 2'b10;
        else if (ID_RegDst)
            exp_EX_LinkRegDst = 2'b01;
        else
            exp_EX_LinkRegDst = 2'b00;

        // EX_SignExtImm combinational logic
        if (ID_SignExtImm[16])
            exp_EX_SignExtImm = {15'h7FFF, ID_SignExtImm};
        else
            exp_EX_SignExtImm = {15'h0000, ID_SignExtImm};

        // EX_Rd and EX_Shamt combinational logic
        exp_EX_Rd    = exp_EX_SignExtImm[15:11];
        exp_EX_Shamt = exp_EX_SignExtImm[10:6];

        // Sequential outputs (registered)
        exp_EX_Link          = ID_Link;
        exp_EX_ALUSrcImm     = ID_ALUSrcImm;
        exp_EX_ALUOp         = ID_ALUOp;
        exp_EX_Movn          = ID_Movn;
        exp_EX_Movz          = ID_Movz;
        exp_EX_LLSC          = ID_LLSC;
        exp_EX_MemRead       = ID_MemRead;
        exp_EX_MemWrite      = ID_MemWrite;
        exp_EX_MemByte       = ID_MemByte;
        exp_EX_MemHalf       = ID_MemHalf;
        exp_EX_MemSignExtend = ID_MemSignExtend;
        exp_EX_Left          = ID_Left;
        exp_EX_Right         = ID_Right;
        exp_EX_RegWrite      = ID_RegWrite;
        exp_EX_MemtoReg      = ID_MemtoReg;
        exp_EX_ReverseEndian = ID_ReverseEndian;
        exp_EX_Rs            = ID_Rs;
        exp_EX_Rt            = ID_Rt;
        exp_EX_WantRsByEX    = ID_WantRsByEX;
        exp_EX_NeedRsByEX    = ID_NeedRsByEX;
        exp_EX_WantRtByEX    = ID_WantRtByEX;
        exp_EX_NeedRtByEX    = ID_NeedRtByEX;
        exp_EX_KernelMode    = ID_KernelMode;
        exp_EX_RestartPC     = ID_RestartPC;
        exp_EX_IsBDS         = ID_IsBDS;
        exp_EX_Trap          = ID_Trap;
        exp_EX_TrapCond      = ID_TrapCond;
        exp_EX_EX_CanErr     = ID_EX_CanErr;
        exp_EX_M_CanErr      = ID_M_CanErr;
        exp_EX_ReadData1     = ID_ReadData1;
        exp_EX_ReadData2     = ID_ReadData2;
    endtask

    // Task to check all EX outputs against expected values
    task check_outputs(string test_name);
        if (EX_Link !== exp_EX_Link)
            $fatal(1, "FAIL: %s - EX_Link mismatch: got %b, expected %b", test_name, EX_Link, exp_EX_Link);
        if (EX_LinkRegDst !== exp_EX_LinkRegDst)
            $fatal(1, "FAIL: %s - EX_LinkRegDst mismatch: got %b, expected %b", test_name, EX_LinkRegDst, exp_EX_LinkRegDst);
        if (EX_ALUSrcImm !== exp_EX_ALUSrcImm)
            $fatal(1, "FAIL: %s - EX_ALUSrcImm mismatch: got %b, expected %b", test_name, EX_ALUSrcImm, exp_EX_ALUSrcImm);
        if (EX_ALUOp !== exp_EX_ALUOp)
            $fatal(1, "FAIL: %s - EX_ALUOp mismatch: got %b, expected %b", test_name, EX_ALUOp, exp_EX_ALUOp);
        if (EX_Movn !== exp_EX_Movn)
            $fatal(1, "FAIL: %s - EX_Movn mismatch: got %b, expected %b", test_name, EX_Movn, exp_EX_Movn);
        if (EX_Movz !== exp_EX_Movz)
            $fatal(1, "FAIL: %s - EX_Movz mismatch: got %b, expected %b", test_name, EX_Movz, exp_EX_Movz);
        if (EX_LLSC !== exp_EX_LLSC)
            $fatal(1, "FAIL: %s - EX_LLSC mismatch: got %b, expected %b", test_name, EX_LLSC, exp_EX_LLSC);
        if (EX_MemRead !== exp_EX_MemRead)
            $fatal(1, "FAIL: %s - EX_MemRead mismatch: got %b, expected %b", test_name, EX_MemRead, exp_EX_MemRead);
        if (EX_MemWrite !== exp_EX_MemWrite)
            $fatal(1, "FAIL: %s - EX_MemWrite mismatch: got %b, expected %b", test_name, EX_MemWrite, exp_EX_MemWrite);
        if (EX_MemByte !== exp_EX_MemByte)
            $fatal(1, "FAIL: %s - EX_MemByte mismatch: got %b, expected %b", test_name, EX_MemByte, exp_EX_MemByte);
        if (EX_MemHalf !== exp_EX_MemHalf)
            $fatal(1, "FAIL: %s - EX_MemHalf mismatch: got %b, expected %b", test_name, EX_MemHalf, exp_EX_MemHalf);
        if (EX_MemSignExtend !== exp_EX_MemSignExtend)
            $fatal(1, "FAIL: %s - EX_MemSignExtend mismatch: got %b, expected %b", test_name, EX_MemSignExtend, exp_EX_MemSignExtend);
        if (EX_Left !== exp_EX_Left)
            $fatal(1, "FAIL: %s - EX_Left mismatch: got %b, expected %b", test_name, EX_Left, exp_EX_Left);
        if (EX_Right !== exp_EX_Right)
            $fatal(1, "FAIL: %s - EX_Right mismatch: got %b, expected %b", test_name, EX_Right, exp_EX_Right);
        if (EX_RegWrite !== exp_EX_RegWrite)
            $fatal(1, "FAIL: %s - EX_RegWrite mismatch: got %b, expected %b", test_name, EX_RegWrite, exp_EX_RegWrite);
        if (EX_MemtoReg !== exp_EX_MemtoReg)
            $fatal(1, "FAIL: %s - EX_MemtoReg mismatch: got %b, expected %b", test_name, EX_MemtoReg, exp_EX_MemtoReg);
        if (EX_ReverseEndian !== exp_EX_ReverseEndian)
            $fatal(1, "FAIL: %s - EX_ReverseEndian mismatch: got %b, expected %b", test_name, EX_ReverseEndian, exp_EX_ReverseEndian);
        if (EX_Rs !== exp_EX_Rs)
            $fatal(1, "FAIL: %s - EX_Rs mismatch: got %b, expected %b", test_name, EX_Rs, exp_EX_Rs);
        if (EX_Rt !== exp_EX_Rt)
            $fatal(1, "FAIL: %s - EX_Rt mismatch: got %b, expected %b", test_name, EX_Rt, exp_EX_Rt);
        if (EX_WantRsByEX !== exp_EX_WantRsByEX)
            $fatal(1, "FAIL: %s - EX_WantRsByEX mismatch: got %b, expected %b", test_name, EX_WantRsByEX, exp_EX_WantRsByEX);
        if (EX_NeedRsByEX !== exp_EX_NeedRsByEX)
            $fatal(1, "FAIL: %s - EX_NeedRsByEX mismatch: got %b, expected %b", test_name, EX_NeedRsByEX, exp_EX_NeedRsByEX);
        if (EX_WantRtByEX !== exp_EX_WantRtByEX)
            $fatal(1, "FAIL: %s - EX_WantRtByEX mismatch: got %b, expected %b", test_name, EX_WantRtByEX, exp_EX_WantRtByEX);
        if (EX_NeedRtByEX !== exp_EX_NeedRtByEX)
            $fatal(1, "FAIL: %s - EX_NeedRtByEX mismatch: got %b, expected %b", test_name, EX_NeedRtByEX, exp_EX_NeedRtByEX);
        if (EX_KernelMode !== exp_EX_KernelMode)
            $fatal(1, "FAIL: %s - EX_KernelMode mismatch: got %b, expected %b", test_name, EX_KernelMode, exp_EX_KernelMode);
        if (EX_RestartPC !== exp_EX_RestartPC)
            $fatal(1, "FAIL: %s - EX_RestartPC mismatch: got %h, expected %h", test_name, EX_RestartPC, exp_EX_RestartPC);
        if (EX_IsBDS !== exp_EX_IsBDS)
            $fatal(1, "FAIL: %s - EX_IsBDS mismatch: got %b, expected %b", test_name, EX_IsBDS, exp_EX_IsBDS);
        if (EX_Trap !== exp_EX_Trap)
            $fatal(1, "FAIL: %s - EX_Trap mismatch: got %b, expected %b", test_name, EX_Trap, exp_EX_Trap);
        if (EX_TrapCond !== exp_EX_TrapCond)
            $fatal(1, "FAIL: %s - EX_TrapCond mismatch: got %b, expected %b", test_name, EX_TrapCond, exp_EX_TrapCond);
        if (EX_EX_CanErr !== exp_EX_EX_CanErr)
            $fatal(1, "FAIL: %s - EX_EX_CanErr mismatch: got %b, expected %b", test_name, EX_EX_CanErr, exp_EX_EX_CanErr);
        if (EX_M_CanErr !== exp_EX_M_CanErr)
            $fatal(1, "FAIL: %s - EX_M_CanErr mismatch: got %b, expected %b", test_name, EX_M_CanErr, exp_EX_M_CanErr);
        if (EX_ReadData1 !== exp_EX_ReadData1)
            $fatal(1, "FAIL: %s - EX_ReadData1 mismatch: got %h, expected %h", test_name, EX_ReadData1, exp_EX_ReadData1);
        if (EX_ReadData2 !== exp_EX_ReadData2)
            $fatal(1, "FAIL: %s - EX_ReadData2 mismatch: got %h, expected %h", test_name, EX_ReadData2, exp_EX_ReadData2);
        if (EX_SignExtImm !== exp_EX_SignExtImm)
            $fatal(1, "FAIL: %s - EX_SignExtImm mismatch: got %h, expected %h", test_name, EX_SignExtImm, exp_EX_SignExtImm);
        if (EX_Rd !== exp_EX_Rd)
            $fatal(1, "FAIL: %s - EX_Rd mismatch: got %b, expected %b", test_name, EX_Rd, exp_EX_Rd);
        if (EX_Shamt !== exp_EX_Shamt)
            $fatal(1, "FAIL: %s - EX_Shamt mismatch: got %b, expected %b", test_name, EX_Shamt, exp_EX_Shamt);
    endtask

    // Task to apply a clock cycle and check outputs
    task cycle_and_check(string test_name);
        @(negedge clock);
        compute_expected_outputs();
        @(posedge clock);
        #1; // Small delay to allow outputs to settle
        check_outputs(test_name);
    endtask

    // Task to apply reset
    task apply_reset();
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        set_id_inputs(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
        @(posedge clock);
        #1;
        // After reset, all registered outputs should be 0
        exp_EX_Link          = 0;
        exp_EX_ALUSrcImm     = 0;
        exp_EX_ALUOp         = 0;
        exp_EX_Movn          = 0;
        exp_EX_Movz          = 0;
        exp_EX_LLSC          = 0;
        exp_EX_MemRead       = 0;
        exp_EX_MemWrite      = 0;
        exp_EX_MemByte       = 0;
        exp_EX_MemHalf       = 0;
        exp_EX_MemSignExtend = 0;
        exp_EX_Left          = 0;
        exp_EX_Right         = 0;
        exp_EX_RegWrite      = 0;
        exp_EX_MemtoReg      = 0;
        exp_EX_ReverseEndian = 0;
        exp_EX_Rs            = 0;
        exp_EX_Rt            = 0;
        exp_EX_WantRsByEX    = 0;
        exp_EX_NeedRsByEX    = 0;
        exp_EX_WantRtByEX    = 0;
        exp_EX_NeedRtByEX    = 0;
        exp_EX_KernelMode    = 0;
        exp_EX_RestartPC     = 0;
        exp_EX_IsBDS         = 0;
        exp_EX_Trap          = 0;
        exp_EX_TrapCond      = 0;
        exp_EX_EX_CanErr     = 0;
        exp_EX_M_CanErr      = 0;
        exp_EX_ReadData1     = 0;
        exp_EX_ReadData2     = 0;
        // Combinational outputs depend on ID_SignExtImm (which is 0)
        exp_EX_LinkRegDst    = 2'b00;
        exp_EX_SignExtImm    = 32'h00000000;
        exp_EX_Rd            = 5'b00000;
        exp_EX_Shamt         = 5'b00000;
        check_outputs("RESET");
        reset = 0;
        @(negedge clock);
    endtask

    // Main test sequence
    initial begin
        clock = 0;
        reset = 0;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        set_id_inputs(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // Apply reset
        apply_reset();

        // =============================================
        // Test 1: Normal operation - pass through all signals
        // =============================================
        set_id_inputs(
            .link(1), .regdst(1), .alusrcimm(1), .aluop(5'h1F),
            .movn(1), .movz(1), .llsc(1), .memread(1), .memwrite(1),
            .membyte(1), .memhalf(1), .memsignextend(1), .left(1), .right(1),
            .regwrite(1), .memtoreg(1), .reverseendian(1),
            .rs(5'h1A), .rt(5'h0B),
            .wantrsbyex(1), .needrsbyex(1), .wantrtbyex(1), .needrtbyex(1),
            .kernelmode(1), .restartpc(32'hDEADBEEF),
            .isbds(1), .trap(1), .trapcond(1), .ex_canerr(1), .m_canerr(1),
            .readdata1(32'hAAAA5555), .readdata2(32'h5555AAAA),
            .signextimm(17'h1ABCD)
        );
        cycle_and_check("NORMAL_OP_ALL_ONES");

        // =============================================
        // Test 2: Normal operation - all zeros
        // =============================================
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(5'h00),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(5'h00), .rt(5'h00),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(32'h00000000),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(32'h00000000), .readdata2(32'h00000000),
            .signextimm(17'h00000)
        );
        cycle_and_check("NORMAL_OP_ALL_ZEROS");

        // =============================================
        // Test 3: EX_LinkRegDst combinations
        // =============================================
        // Link=1, RegDst=X => 2'b10
        set_id_inputs(
            .link(1), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(0)
        );
        cycle_and_check("LINKREGDST_LINK1_REGDST0");

        // Link=0, RegDst=1 => 2'b01
        set_id_inputs(
            .link(0), .regdst(1), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(0)
        );
        cycle_and_check("LINKREGDST_LINK0_REGDST1");

        // Link=0, RegDst=0 => 2'b00
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(0)
        );
        cycle_and_check("LINKREGDST_LINK0_REGDST0");

        // =============================================
        // Test 4: Sign extension - positive value
        // =============================================
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(17'h0AAAA)
        );
        cycle_and_check("SIGNEXT_POSITIVE");

        // =============================================
        // Test 5: Sign extension - negative value
        // =============================================
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(17'h1AAAA)
        );
        cycle_and_check("SIGNEXT_NEGATIVE");

        // =============================================
        // Test 6: EX_Rd and EX_Shamt extraction
        // =============================================
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(17'h0FEDC) // bits[15:11]=5'b11111, bits[10:6]=5'b01110
        );
        cycle_and_check("RD_SHAMT_EXTRACTION");

        // =============================================
        // Test 7: ID_Stall - pipeline should hold values
        // =============================================
        // First, load a known value
        set_id_inputs(
            .link(1), .regdst(1), .alusrcimm(1), .aluop(5'h0A),
            .movn(1), .movz(0), .llsc(1), .memread(0), .memwrite(1),
            .membyte(0), .memhalf(1), .memsignextend(0), .left(1), .right(0),
            .regwrite(1), .memtoreg(0), .reverseendian(1),
            .rs(5'h03), .rt(5'h1C),
            .wantrsbyex(1), .needrsbyex(0), .wantrtbyex(1), .needrtbyex(0),
            .kernelmode(1), .restartpc(32'h12345678),
            .isbds(0), .trap(1), .trapcond(0), .ex_canerr(1), .m_canerr(0),
            .readdata1(32'h11111111), .readdata2(32'h22222222),
            .signextimm(17'h05555)
        );
        cycle_and_check("PRE_STALL_LOAD");

        // Now assert ID_Stall and change inputs
        ID_Stall = 1;
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(5'h15),
            .movn(0), .movz(1), .llsc(0), .memread(1), .memwrite(0),
            .membyte(1), .memhalf(0), .memsignextend(1), .left(0), .right(1),
            .regwrite(0), .memtoreg(1), .reverseendian(0),
            .rs(5'h1F), .rt(5'h00),
            .wantrsbyex(0), .needrsbyex(1), .wantrtbyex(0), .needrtbyex(1),
            .kernelmode(0), .restartpc(32'hFFFFFFFF),
            .isbds(1), .trap(0), .trapcond(1), .ex_canerr(0), .m_canerr(1),
            .readdata1(32'h33333333), .readdata2(32'h44444444),
            .signextimm(17'h1AAAA)
        );
        // Expected outputs should remain as previous cycle (stall holds values)
        // We need to manually set expected to previous values
        exp_EX_Link          = 1;
        exp_EX_ALUSrcImm     = 1;
        exp_EX_ALUOp         = 5'h0A;
        exp_EX_Movn          = 1;
        exp_EX_Movz          = 0;
        exp_EX_LLSC          = 1;
        exp_EX_MemRead       = 0;
        exp_EX_MemWrite      = 1;
        exp_EX_MemByte       = 0;
        exp_EX_MemHalf       = 1;
        exp_EX_MemSignExtend = 0;
        exp_EX_Left          = 1;
        exp_EX_Right         = 0;
        exp_EX_RegWrite      = 1;
        exp_EX_MemtoReg      = 0;
        exp_EX_ReverseEndian = 1;
        exp_EX_Rs            = 5'h03;
        exp_EX_Rt            = 5'h1C;
        exp_EX_WantRsByEX    = 1;
        exp_EX_NeedRsByEX    = 0;
        exp_EX_WantRtByEX    = 1;
        exp_EX_NeedRtByEX    = 0;
        exp_EX_KernelMode    = 1;
        exp_EX_RestartPC     = 32'h12345678;
        exp_EX_IsBDS         = 0;
        exp_EX_Trap          = 1;
        exp_EX_TrapCond      = 0;
        exp_EX_EX_CanErr     = 1;
        exp_EX_M_CanErr      = 0;
        exp_EX_ReadData1     = 32'h11111111;
        exp_EX_ReadData2     = 32'h22222222;
        // Combinational outputs still reflect current ID inputs
        exp_EX_LinkRegDst    = 2'b00; // Link=0, RegDst=0
        exp_EX_SignExtImm    = {15'h7FFF, 17'h1AAAA};
        exp_EX_Rd            = exp_EX_SignExtImm[15:11];
        exp_EX_Shamt         = exp_EX_SignExtImm[10:6];
        @(negedge clock);
        @(posedge clock);
        #1;
        check_outputs("ID_STALL_HOLD");
        ID_Stall = 0;

        // =============================================
        // Test 8: EX_Stall - pipeline should hold values
        // =============================================
        // Load new values first
        set_id_inputs(
            .link(0), .regdst(1), .alusrcimm(0), .aluop(5'h1E),
            .movn(0), .movz(0), .llsc(0), .memread(1), .memwrite(1),
            .membyte(1), .memhalf(1), .memsignextend(1), .left(1), .right(1),
            .regwrite(1), .memtoreg(1), .reverseendian(0),
            .rs(5'h0F), .rt(5'h0E),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(32'hABCDEF01),
            .isbds(1), .trap(1), .trapcond(1), .ex_canerr(1), .m_canerr(1),
            .readdata1(32'h55555555), .readdata2(32'hAAAAAAAA),
            .signextimm(17'h00001)
        );
        cycle_and_check("PRE_EX_STALL_LOAD");

        // Assert EX_Stall and change inputs
        EX_Stall = 1;
        set_id_inputs(
            .link(1), .regdst(0), .alusrcimm(1), .aluop(5'h00),
            .movn(1), .movz(1), .llsc(1), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(1),
            .rs(5'h10), .rt(5'h20),
            .wantrsbyex(1), .needrsbyex(1), .wantrtbyex(1), .needrtbyex(1),
            .kernelmode(1), .restartpc(32'h00000000),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(32'h00000000), .readdata2(32'h00000000),
            .signextimm(17'h10000)
        );
        // Expected outputs should remain as previous cycle
        exp_EX_Link          = 0;
        exp_EX_ALUSrcImm     = 0;
        exp_EX_ALUOp         = 5'h1E;
        exp_EX_Movn          = 0;
        exp_EX_Movz          = 0;
        exp_EX_LLSC          = 0;
        exp_EX_MemRead       = 1;
        exp_EX_MemWrite      = 1;
        exp_EX_MemByte       = 1;
        exp_EX_MemHalf       = 1;
        exp_EX_MemSignExtend = 1;
        exp_EX_Left          = 1;
        exp_EX_Right         = 1;
        exp_EX_RegWrite      = 1;
        exp_EX_MemtoReg      = 1;
        exp_EX_ReverseEndian = 0;
        exp_EX_Rs            = 5'h0F;
        exp_EX_Rt            = 5'h0E;
        exp_EX_WantRsByEX    = 0;
        exp_EX_NeedRsByEX    = 0;
        exp_EX_WantRtByEX    = 0;
        exp_EX_NeedRtByEX    = 0;
        exp_EX_KernelMode    = 0;
        exp_EX_RestartPC     = 32'hABCDEF01;
        exp_EX_IsBDS         = 1;
        exp_EX_Trap          = 1;
        exp_EX_TrapCond      = 1;
        exp_EX_EX_CanErr     = 1;
        exp_EX_M_CanErr      = 1;
        exp_EX_ReadData1     = 32'h55555555;
        exp_EX_ReadData2     = 32'hAAAAAAAA;
        // Combinational outputs still reflect current ID inputs
        exp_EX_LinkRegDst    = 2'b10; // Link=1
        exp_EX_SignExtImm    = {15'h7FFF, 17'h10000};
        exp_EX_Rd            = exp_EX_SignExtImm[15:11];
        exp_EX_Shamt         = exp_EX_SignExtImm[10:6];
        @(negedge clock);
        @(posedge clock);
        #1;
        check_outputs("EX_STALL_HOLD");
        EX_Stall = 0;

        // =============================================
        // Test 9: ID_Flush - should clear registered outputs
        // =============================================
        // Load values first
        set_id_inputs(
            .link(1), .regdst(1), .alusrcimm(1), .aluop(5'h1F),
            .movn(1), .movz(1), .llsc(1), .memread(1), .memwrite(1),
            .membyte(1), .memhalf(1), .memsignextend(1), .left(1), .right(1),
            .regwrite(1), .memtoreg(1), .reverseendian(1),
            .rs(5'h1F), .rt(5'h1F),
            .wantrsbyex(1), .needrsbyex(1), .wantrtbyex(1), .needrtbyex(1),
            .kernelmode(1), .restartpc(32'hFFFFFFFF),
            .isbds(1), .trap(1), .trapcond(1), .ex_canerr(1), .m_canerr(1),
            .readdata1(32'hFFFFFFFF), .readdata2(32'hFFFFFFFF),
            .signextimm(17'h1FFFF)
        );
        cycle_and_check("PRE_FLUSH_LOAD");

        // Assert ID_Flush
        ID_Flush = 1;
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(0)
        );
        // Expected: registered outputs cleared, combinational still reflect ID
        exp_EX_Link          = 0;
        exp_EX_ALUSrcImm     = 0;
        exp_EX_ALUOp         = 0;
        exp_EX_Movn          = 0;
        exp_EX_Movz          = 0;
        exp_EX_LLSC          = 0;
        exp_EX_MemRead       = 0;
        exp_EX_MemWrite      = 0;
        exp_EX_MemByte       = 0;
        exp_EX_MemHalf       = 0;
        exp_EX_MemSignExtend = 0;
        exp_EX_Left          = 0;
        exp_EX_Right         = 0;
        exp_EX_RegWrite      = 0;
        exp_EX_MemtoReg      = 0;
        exp_EX_ReverseEndian = 0;
        exp_EX_Rs            = 0;
        exp_EX_Rt            = 0;
        exp_EX_WantRsByEX    = 0;
        exp_EX_NeedRsByEX    = 0;
        exp_EX_WantRtByEX    = 0;
        exp_EX_NeedRtByEX    = 0;
        exp_EX_KernelMode    = 0;
        exp_EX_RestartPC     = 0;
        exp_EX_IsBDS         = 0;
        exp_EX_Trap          = 0;
        exp_EX_TrapCond      = 0;
        exp_EX_EX_CanErr     = 0;
        exp_EX_M_CanErr      = 0;
        exp_EX_ReadData1     = 0;
        exp_EX_ReadData2     = 0;
        exp_EX_LinkRegDst    = 2'b00;
        exp_EX_SignExtImm    = 32'h00000000;
        exp_EX_Rd            = 5'b00000;
        exp_EX_Shamt         = 5'b00000;
        @(negedge clock);
        @(posedge clock);
        #1;
        check_outputs("ID_FLUSH_CLEAR");
        ID_Flush = 0;

        // =============================================
        // Test 10: Flush overrides Stall
        // =============================================
        // Load values
        set_id_inputs(
            .link(1), .regdst(1), .alusrcimm(1), .aluop(5'h0F),
            .movn(1), .movz(0), .llsc(1), .memread(0), .memwrite(1),
            .membyte(0), .memhalf(1), .memsignextend(0), .left(1), .right(0),
            .regwrite(1), .memtoreg(0), .reverseendian(1),
            .rs(5'h0A), .rt(5'h0B),
            .wantrsbyex(1), .needrsbyex(0), .wantrtbyex(1), .needrtbyex(0),
            .kernelmode(1), .restartpc(32'hCAFEBABE),
            .isbds(0), .trap(1), .trapcond(0), .ex_canerr(1), .m_canerr(0),
            .readdata1(32'hDEADBEEF), .readdata2(32'hBEEFDEAD),
            .signextimm(17'h01234)
        );
        cycle_and_check("PRE_FLUSH_STALL_LOAD");

        // Assert both ID_Stall and ID_Flush
        ID_Stall = 1;
        ID_Flush = 1;
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(0)
        );
        // Flush should win: registered outputs cleared
        exp_EX_Link          = 0;
        exp_EX_ALUSrcImm     = 0;
        exp_EX_ALUOp         = 0;
        exp_EX_Movn          = 0;
        exp_EX_Movz          = 0;
        exp_EX_LLSC          = 0;
        exp_EX_MemRead       = 0;
        exp_EX_MemWrite      = 0;
        exp_EX_MemByte       = 0;
        exp_EX_MemHalf       = 0;
        exp_EX_MemSignExtend = 0;
        exp_EX_Left          = 0;
        exp_EX_Right         = 0;
        exp_EX_RegWrite      = 0;
        exp_EX_MemtoReg      = 0;
        exp_EX_ReverseEndian = 0;
        exp_EX_Rs            = 0;
        exp_EX_Rt            = 0;
        exp_EX_WantRsByEX    = 0;
        exp_EX_NeedRsByEX    = 0;
        exp_EX_WantRtByEX    = 0;
        exp_EX_NeedRtByEX    = 0;
        exp_EX_KernelMode    = 0;
        exp_EX_RestartPC     = 0;
        exp_EX_IsBDS         = 0;
        exp_EX_Trap          = 0;
        exp_EX_TrapCond      = 0;
        exp_EX_EX_CanErr     = 0;
        exp_EX_M_CanErr      = 0;
        exp_EX_ReadData1     = 0;
        exp_EX_ReadData2     = 0;
        exp_EX_LinkRegDst    = 2'b00;
        exp_EX_SignExtImm    = 32'h00000000;
        exp_EX_Rd            = 5'b00000;
        exp_EX_Shamt         = 5'b00000;
        @(negedge clock);
        @(posedge clock);
        #1;
        check_outputs("FLUSH_OVERRIDES_STALL");
        ID_Stall = 0;
        ID_Flush = 0;

        // =============================================
        // Test 11: Reset overrides everything
        // =============================================
        // Load values
        set_id_inputs(
            .link(1), .regdst(1), .alusrcimm(1), .aluop(5'h1F),
            .movn(1), .movz(1), .llsc(1), .memread(1), .memwrite(1),
            .membyte(1), .memhalf(1), .memsignextend(1), .left(1), .right(1),
            .regwrite(1), .memtoreg(1), .reverseendian(1),
            .rs(5'h1F), .rt(5'h1F),
            .wantrsbyex(1), .needrsbyex(1), .wantrtbyex(1), .needrtbyex(1),
            .kernelmode(1), .restartpc(32'hFFFFFFFF),
            .isbds(1), .trap(1), .trapcond(1), .ex_canerr(1), .m_canerr(1),
            .readdata1(32'hFFFFFFFF), .readdata2(32'hFFFFFFFF),
            .signextimm(17'h1FFFF)
        );
        cycle_and_check("PRE_RESET_LOAD");

        // Assert reset
        reset = 1;
        @(posedge clock);
        #1;
        // All registered outputs should be 0
        exp_EX_Link          = 0;
        exp_EX_ALUSrcImm     = 0;
        exp_EX_ALUOp         = 0;
        exp_EX_Movn          = 0;
        exp_EX_Movz          = 0;
        exp_EX_LLSC          = 0;
        exp_EX_MemRead       = 0;
        exp_EX_MemWrite      = 0;
        exp_EX_MemByte       = 0;
        exp_EX_MemHalf       = 0;
        exp_EX_MemSignExtend = 0;
        exp_EX_Left          = 0;
        exp_EX_Right         = 0;
        exp_EX_RegWrite      = 0;
        exp_EX_MemtoReg      = 0;
        exp_EX_ReverseEndian = 0;
        exp_EX_Rs            = 0;
        exp_EX_Rt            = 0;
        exp_EX_WantRsByEX    = 0;
        exp_EX_NeedRsByEX    = 0;
        exp_EX_WantRtByEX    = 0;
        exp_EX_NeedRtByEX    = 0;
        exp_EX_KernelMode    = 0;
        exp_EX_RestartPC     = 0;
        exp_EX_IsBDS         = 0;
        exp_EX_Trap          = 0;
        exp_EX_TrapCond      = 0;
        exp_EX_EX_CanErr     = 0;
        exp_EX_M_CanErr      = 0;
        exp_EX_ReadData1     = 0;
        exp_EX_ReadData2     = 0;
        exp_EX_LinkRegDst    = 2'b00;
        exp_EX_SignExtImm    = 32'h00000000;
        exp_EX_Rd            = 5'b00000;
        exp_EX_Shamt         = 5'b00000;
        check_outputs("RESET_OVERRIDES");
        reset = 0;

        // =============================================
        // Test 12: Random values test
        // =============================================
        set_id_inputs(
            .link(1), .regdst(0), .alusrcimm(1), .aluop(5'h0C),
            .movn(0), .movz(1), .llsc(0), .memread(1), .memwrite(0),
            .membyte(1), .memhalf(0), .memsignextend(1), .left(0), .right(1),
            .regwrite(0), .memtoreg(1), .reverseendian(0),
            .rs(5'h11), .rt(5'h22),
            .wantrsbyex(0), .needrsbyex(1), .wantrtbyex(0), .needrtbyex(1),
            .kernelmode(0), .restartpc(32'hA5A5A5A5),
            .isbds(1), .trap(0), .trapcond(1), .ex_canerr(0), .m_canerr(1),
            .readdata1(32'h12345678), .readdata2(32'h9ABCDEF0),
            .signextimm(17'h0C3A5)
        );
        cycle_and_check("RANDOM_VALUES_1");

        set_id_inputs(
            .link(0), .regdst(1), .alusrcimm(0), .aluop(5'h13),
            .movn(1), .movz(0), .llsc(1), .memread(0), .memwrite(1),
            .membyte(0), .memhalf(1), .memsignextend(0), .left(1), .right(0),
            .regwrite(1), .memtoreg(0), .reverseendian(1),
            .rs(5'h07), .rt(5'h18),
            .wantrsbyex(1), .needrsbyex(0), .wantrtbyex(1), .needrtbyex(0),
            .kernelmode(1), .restartpc(32'h5A5A5A5A),
            .isbds(0), .trap(1), .trapcond(0), .ex_canerr(1), .m_canerr(0),
            .readdata1(32'hFEDCBA98), .readdata2(32'h76543210),
            .signextimm(17'h1E7A5)
        );
        cycle_and_check("RANDOM_VALUES_2");

        // =============================================
        // Test 13: Corner case - sign extension boundary
        // =============================================
        // Test with bit 16 = 0, max positive
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(17'h0FFFF) // Max positive 17-bit value
        );
        cycle_and_check("SIGNEXT_MAX_POSITIVE");

        // Test with bit 16 = 1, max negative (most negative)
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(17'h10000) // Most negative 17-bit value
        );
        cycle_and_check("SIGNEXT_MAX_NEGATIVE");

        // =============================================
        // Test 14: EX_Stall with ID_Stall simultaneously
        // =============================================
        set_id_inputs(
            .link(1), .regdst(1), .alusrcimm(1), .aluop(5'h1A),
            .movn(1), .movz(1), .llsc(1), .memread(1), .memwrite(1),
            .membyte(1), .memhalf(1), .memsignextend(1), .left(1), .right(1),
            .regwrite(1), .memtoreg(1), .reverseendian(1),
            .rs(5'h0D), .rt(5'h0E),
            .wantrsbyex(1), .needrsbyex(1), .wantrtbyex(1), .needrtbyex(1),
            .kernelmode(1), .restartpc(32'h0F0F0F0F),
            .isbds(1), .trap(1), .trapcond(1), .ex_canerr(1), .m_canerr(1),
            .readdata1(32'h0F0F0F0F), .readdata2(32'hF0F0F0F0),
            .signextimm(17'h0AAAA)
        );
        cycle_and_check("PRE_DUAL_STALL_LOAD");

        // Assert both stalls
        ID_Stall = 1;
        EX_Stall = 1;
        set_id_inputs(
            .link(0), .regdst(0), .alusrcimm(0), .aluop(0),
            .movn(0), .movz(0), .llsc(0), .memread(0), .memwrite(0),
            .membyte(0), .memhalf(0), .memsignextend(0), .left(0), .right(0),
            .regwrite(0), .memtoreg(0), .reverseendian(0),
            .rs(0), .rt(0),
            .wantrsbyex(0), .needrsbyex(0), .wantrtbyex(0), .needrtbyex(0),
            .kernelmode(0), .restartpc(0),
            .isbds(0), .trap(0), .trapcond(0), .ex_canerr(0), .m_canerr(0),
            .readdata1(0), .readdata2(0),
            .signextimm(0)
        );
        // Both stalls should hold previous values
        exp_EX_Link          = 1;
        exp_EX_ALUSrcImm     = 1;
        exp_EX_ALUOp         = 5'h1A;
        exp_EX_Movn          = 1;
        exp_EX_Movz          = 1;
        exp_EX_LLSC          = 1;
        exp_EX_MemRead       = 1;
        exp_EX_MemWrite      = 1;
        exp_EX_MemByte       = 1;
        exp_EX_MemHalf       = 1;
        exp_EX_MemSignExtend = 1;
        exp_EX_Left          = 1;
        exp_EX_Right         = 1;
        exp_EX_RegWrite      = 1;
        exp_EX_MemtoReg      = 1;
        exp_EX_ReverseEndian = 1;
        exp_EX_Rs            = 5'h0D;
        exp_EX_Rt            = 5'h0E;
        exp_EX_WantRsByEX    = 1;
        exp_EX_NeedRsByEX    = 1;
        exp_EX_WantRtByEX    = 1;
        exp_EX_NeedRtByEX    = 1;
        exp_EX_KernelMode    = 1;
        exp_EX_RestartPC     = 32'h0F0F0F0F;
        exp_EX_IsBDS         = 1;
        exp_EX_Trap          = 1;
        exp_EX_TrapCond      = 1;
        exp_EX_EX_CanErr     = 1;
        exp_EX_M_CanErr      = 1;
        exp_EX_ReadData1     = 32'h0F0F0F0F;
        exp_EX_ReadData2     = 32'hF0F0F0F0;
        exp_EX_LinkRegDst    = 2'b00;
        exp_EX_SignExtImm    = 32'h00000000;
        exp_EX_Rd            = 5'b00000;
        exp_EX_Shamt         = 5'b00000;
        @(negedge clock);
        @(posedge clock);
        #1;
        check_outputs("DUAL_STALL_HOLD");
        ID_Stall = 0;
        EX_Stall = 0;

        // =============================================
        // Test 15: Continuous operation without stalls
        // =============================================
        for (int i = 0; i < 5; i++) begin
            set_id_inputs(
                .link(i[0]), .regdst(i[1]), .alusrcimm(i[2]), .aluop(i[4:0]),
                .movn(i[0]), .movz(i[1]), .llsc(i[2]), .memread(i[3]), .memwrite(i[4]),
                .membyte(i[0]), .memhalf(i[1]), .memsignextend(i[2]), .left(i[3]), .right(i[4]),
                .regwrite(i[0]), .memtoreg(i[1]), .reverseendian(i[2]),
                .rs(i[4:0]), .rt(~i[4:0]),
                .wantrsbyex(i[0]), .needrsbyex(i[1]), .wantrtbyex(i[2]), .needrtbyex(i[3]),
                .kernelmode(i[4]), .restartpc({28'h0, i[3:0]}),
                .isbds(i[0]), .trap(i[1]), .trapcond(i[2]), .ex_canerr(i[3]), .m_canerr(i[4]),
                .readdata1({28'h0, i[3:0]}), .readdata2({28'hF, i[3:0]}),
                .signextimm({12'h0, i[4:0]})
            );
            cycle_and_check($sformatf("CONTINUOUS_OP_%0d", i));
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

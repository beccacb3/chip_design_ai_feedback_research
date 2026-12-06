// Testbench for REQ_EX_STALL requirement
// Verifies that when EX_Stall is asserted (and reset is not asserted),
// all pipeline registers hold their current values.

`timescale 1ns / 1ps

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

    // Function to compute expected EX_SignExtImm from ID_SignExtImm
    function automatic [31:0] compute_signextimm(input [16:0] imm);
        compute_signextimm = {{15{imm[16]}}, imm};
    endfunction

    // Function to compute expected EX_Rd from sign-extended immediate
    function automatic [4:0] compute_rd(input [31:0] signextimm);
        compute_rd = signextimm[20:16];
    endfunction

    // Function to compute expected EX_Shamt from sign-extended immediate
    function automatic [4:0] compute_shamt(input [31:0] signextimm);
        compute_shamt = signextimm[10:6];
    endfunction

    // Function to compute expected EX_LinkRegDst
    function automatic [1:0] compute_linkregdst(input logic link, input logic regdst);
        if (link)
            compute_linkregdst = 2'b10;
        else if (regdst)
            compute_linkregdst = 2'b01;
        else
            compute_linkregdst = 2'b00;
    endfunction

    // Task to initialize all inputs to known values
    task automatic init_inputs();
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

    // Task to apply a set of input values
    task automatic apply_inputs(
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
        ID_Link         = link;
        ID_RegDst       = regdst;
        ID_ALUSrcImm    = alusrcimm;
        ID_ALUOp        = aluop;
        ID_Movn         = movn;
        ID_Movz         = movz;
        ID_LLSC         = llsc;
        ID_MemRead      = memread;
        ID_MemWrite     = memwrite;
        ID_MemByte      = membyte;
        ID_MemHalf      = memhalf;
        ID_MemSignExtend = memsignextend;
        ID_Left         = left;
        ID_Right        = right;
        ID_RegWrite     = regwrite;
        ID_MemtoReg     = memtoreg;
        ID_ReverseEndian = reverseendian;
        ID_Rs           = rs;
        ID_Rt           = rt;
        ID_WantRsByEX   = wantrsbyex;
        ID_NeedRsByEX   = needrsbyex;
        ID_WantRtByEX   = wantrtbyex;
        ID_NeedRtByEX   = needrtbyex;
        ID_KernelMode   = kernelmode;
        ID_RestartPC    = restartpc;
        ID_IsBDS        = isbds;
        ID_Trap         = trap;
        ID_TrapCond     = trapcond;
        ID_EX_CanErr    = ex_canerr;
        ID_M_CanErr     = m_canerr;
        ID_ReadData1    = readdata1;
        ID_ReadData2    = readdata2;
        ID_SignExtImm   = signextimm;
    endtask

    // Task to capture expected output values from current DUT outputs
    task automatic capture_expected(
        output logic        exp_link,
        output logic [1:0]  exp_linkregdst,
        output logic        exp_alusrcimm,
        output logic [4:0]  exp_aluop,
        output logic        exp_movn,
        output logic        exp_movz,
        output logic        exp_llsc,
        output logic        exp_memread,
        output logic        exp_memwrite,
        output logic        exp_membyte,
        output logic        exp_memhalf,
        output logic        exp_memsignextend,
        output logic        exp_left,
        output logic        exp_right,
        output logic        exp_regwrite,
        output logic        exp_memtoreg,
        output logic        exp_reverseendian,
        output logic [4:0]  exp_rs,
        output logic [4:0]  exp_rt,
        output logic        exp_wantrsbyex,
        output logic        exp_needrsbyex,
        output logic        exp_wantrtbyex,
        output logic        exp_needrtbyex,
        output logic        exp_kernelmode,
        output logic [31:0] exp_restartpc,
        output logic        exp_isbds,
        output logic        exp_trap,
        output logic        exp_trapcond,
        output logic        exp_ex_canerr,
        output logic        exp_m_canerr,
        output logic [31:0] exp_readdata1,
        output logic [31:0] exp_readdata2,
        output logic [31:0] exp_signextimm,
        output logic [4:0]  exp_rd,
        output logic [4:0]  exp_shamt
    );
        exp_link         = EX_Link;
        exp_linkregdst   = EX_LinkRegDst;
        exp_alusrcimm    = EX_ALUSrcImm;
        exp_aluop        = EX_ALUOp;
        exp_movn         = EX_Movn;
        exp_movz         = EX_Movz;
        exp_llsc         = EX_LLSC;
        exp_memread      = EX_MemRead;
        exp_memwrite     = EX_MemWrite;
        exp_membyte      = EX_MemByte;
        exp_memhalf      = EX_MemHalf;
        exp_memsignextend = EX_MemSignExtend;
        exp_left         = EX_Left;
        exp_right        = EX_Right;
        exp_regwrite     = EX_RegWrite;
        exp_memtoreg     = EX_MemtoReg;
        exp_reverseendian = EX_ReverseEndian;
        exp_rs           = EX_Rs;
        exp_rt           = EX_Rt;
        exp_wantrsbyex   = EX_WantRsByEX;
        exp_needrsbyex   = EX_NeedRsByEX;
        exp_wantrtbyex   = EX_WantRtByEX;
        exp_needrtbyex   = EX_NeedRtByEX;
        exp_kernelmode   = EX_KernelMode;
        exp_restartpc    = EX_RestartPC;
        exp_isbds        = EX_IsBDS;
        exp_trap         = EX_Trap;
        exp_trapcond     = EX_TrapCond;
        exp_ex_canerr    = EX_EX_CanErr;
        exp_m_canerr     = EX_M_CanErr;
        exp_readdata1    = EX_ReadData1;
        exp_readdata2    = EX_ReadData2;
        exp_signextimm   = EX_SignExtImm;
        exp_rd           = EX_Rd;
        exp_shamt        = EX_Shamt;
    endtask

    // Task to compare current outputs against expected values
    task automatic check_outputs(
        input string scenario,
        input logic        exp_link,
        input logic [1:0]  exp_linkregdst,
        input logic        exp_alusrcimm,
        input logic [4:0]  exp_aluop,
        input logic        exp_movn,
        input logic        exp_movz,
        input logic        exp_llsc,
        input logic        exp_memread,
        input logic        exp_memwrite,
        input logic        exp_membyte,
        input logic        exp_memhalf,
        input logic        exp_memsignextend,
        input logic        exp_left,
        input logic        exp_right,
        input logic        exp_regwrite,
        input logic        exp_memtoreg,
        input logic        exp_reverseendian,
        input logic [4:0]  exp_rs,
        input logic [4:0]  exp_rt,
        input logic        exp_wantrsbyex,
        input logic        exp_needrsbyex,
        input logic        exp_wantrtbyex,
        input logic        exp_needrtbyex,
        input logic        exp_kernelmode,
        input logic [31:0] exp_restartpc,
        input logic        exp_isbds,
        input logic        exp_trap,
        input logic        exp_trapcond,
        input logic        exp_ex_canerr,
        input logic        exp_m_canerr,
        input logic [31:0] exp_readdata1,
        input logic [31:0] exp_readdata2,
        input logic [31:0] exp_signextimm,
        input logic [4:0]  exp_rd,
        input logic [4:0]  exp_shamt
    );
        if (EX_Link !== exp_link)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Link mismatch. Expected %b, got %b", scenario, exp_link, EX_Link);
        if (EX_LinkRegDst !== exp_linkregdst)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LinkRegDst mismatch. Expected %b, got %b", scenario, exp_linkregdst, EX_LinkRegDst);
        if (EX_ALUSrcImm !== exp_alusrcimm)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUSrcImm mismatch. Expected %b, got %b", scenario, exp_alusrcimm, EX_ALUSrcImm);
        if (EX_ALUOp !== exp_aluop)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUOp mismatch. Expected %h, got %h", scenario, exp_aluop, EX_ALUOp);
        if (EX_Movn !== exp_movn)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movn mismatch. Expected %b, got %b", scenario, exp_movn, EX_Movn);
        if (EX_Movz !== exp_movz)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movz mismatch. Expected %b, got %b", scenario, exp_movz, EX_Movz);
        if (EX_LLSC !== exp_llsc)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LLSC mismatch. Expected %b, got %b", scenario, exp_llsc, EX_LLSC);
        if (EX_MemRead !== exp_memread)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemRead mismatch. Expected %b, got %b", scenario, exp_memread, EX_MemRead);
        if (EX_MemWrite !== exp_memwrite)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemWrite mismatch. Expected %b, got %b", scenario, exp_memwrite, EX_MemWrite);
        if (EX_MemByte !== exp_membyte)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemByte mismatch. Expected %b, got %b", scenario, exp_membyte, EX_MemByte);
        if (EX_MemHalf !== exp_memhalf)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemHalf mismatch. Expected %b, got %b", scenario, exp_memhalf, EX_MemHalf);
        if (EX_MemSignExtend !== exp_memsignextend)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemSignExtend mismatch. Expected %b, got %b", scenario, exp_memsignextend, EX_MemSignExtend);
        if (EX_Left !== exp_left)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Left mismatch. Expected %b, got %b", scenario, exp_left, EX_Left);
        if (EX_Right !== exp_right)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Right mismatch. Expected %b, got %b", scenario, exp_right, EX_Right);
        if (EX_RegWrite !== exp_regwrite)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RegWrite mismatch. Expected %b, got %b", scenario, exp_regwrite, EX_RegWrite);
        if (EX_MemtoReg !== exp_memtoreg)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemtoReg mismatch. Expected %b, got %b", scenario, exp_memtoreg, EX_MemtoReg);
        if (EX_ReverseEndian !== exp_reverseendian)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReverseEndian mismatch. Expected %b, got %b", scenario, exp_reverseendian, EX_ReverseEndian);
        if (EX_Rs !== exp_rs)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rs mismatch. Expected %h, got %h", scenario, exp_rs, EX_Rs);
        if (EX_Rt !== exp_rt)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rt mismatch. Expected %h, got %h", scenario, exp_rt, EX_Rt);
        if (EX_WantRsByEX !== exp_wantrsbyex)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRsByEX mismatch. Expected %b, got %b", scenario, exp_wantrsbyex, EX_WantRsByEX);
        if (EX_NeedRsByEX !== exp_needrsbyex)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRsByEX mismatch. Expected %b, got %b", scenario, exp_needrsbyex, EX_NeedRsByEX);
        if (EX_WantRtByEX !== exp_wantrtbyex)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRtByEX mismatch. Expected %b, got %b", scenario, exp_wantrtbyex, EX_WantRtByEX);
        if (EX_NeedRtByEX !== exp_needrtbyex)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRtByEX mismatch. Expected %b, got %b", scenario, exp_needrtbyex, EX_NeedRtByEX);
        if (EX_KernelMode !== exp_kernelmode)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_KernelMode mismatch. Expected %b, got %b", scenario, exp_kernelmode, EX_KernelMode);
        if (EX_RestartPC !== exp_restartpc)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RestartPC mismatch. Expected %h, got %h", scenario, exp_restartpc, EX_RestartPC);
        if (EX_IsBDS !== exp_isbds)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_IsBDS mismatch. Expected %b, got %b", scenario, exp_isbds, EX_IsBDS);
        if (EX_Trap !== exp_trap)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Trap mismatch. Expected %b, got %b", scenario, exp_trap, EX_Trap);
        if (EX_TrapCond !== exp_trapcond)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_TrapCond mismatch. Expected %b, got %b", scenario, exp_trapcond, EX_TrapCond);
        if (EX_EX_CanErr !== exp_ex_canerr)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_EX_CanErr mismatch. Expected %b, got %b", scenario, exp_ex_canerr, EX_EX_CanErr);
        if (EX_M_CanErr !== exp_m_canerr)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_M_CanErr mismatch. Expected %b, got %b", scenario, exp_m_canerr, EX_M_CanErr);
        if (EX_ReadData1 !== exp_readdata1)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData1 mismatch. Expected %h, got %h", scenario, exp_readdata1, EX_ReadData1);
        if (EX_ReadData2 !== exp_readdata2)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData2 mismatch. Expected %h, got %h", scenario, exp_readdata2, EX_ReadData2);
        if (EX_SignExtImm !== exp_signextimm)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_SignExtImm mismatch. Expected %h, got %h", scenario, exp_signextimm, EX_SignExtImm);
        if (EX_Rd !== exp_rd)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rd mismatch. Expected %h, got %h", scenario, exp_rd, EX_Rd);
        if (EX_Shamt !== exp_shamt)
            $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Shamt mismatch. Expected %h, got %h", scenario, exp_shamt, EX_Shamt);
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
    endtask

    // Variables for capturing expected values
    logic        exp_link;
    logic [1:0]  exp_linkregdst;
    logic        exp_alusrcimm;
    logic [4:0]  exp_aluop;
    logic        exp_movn;
    logic        exp_movz;
    logic        exp_llsc;
    logic        exp_memread;
    logic        exp_memwrite;
    logic        exp_membyte;
    logic        exp_memhalf;
    logic        exp_memsignextend;
    logic        exp_left;
    logic        exp_right;
    logic        exp_regwrite;
    logic        exp_memtoreg;
    logic        exp_reverseendian;
    logic [4:0]  exp_rs;
    logic [4:0]  exp_rt;
    logic        exp_wantrsbyex;
    logic        exp_needrsbyex;
    logic        exp_wantrtbyex;
    logic        exp_needrtbyex;
    logic        exp_kernelmode;
    logic [31:0] exp_restartpc;
    logic        exp_isbds;
    logic        exp_trap;
    logic        exp_trapcond;
    logic        exp_ex_canerr;
    logic        exp_m_canerr;
    logic [31:0] exp_readdata1;
    logic [31:0] exp_readdata2;
    logic [31:0] exp_signextimm;
    logic [4:0]  exp_rd;
    logic [4:0]  exp_shamt;

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clock = 1'b0;
        init_inputs();
        apply_reset();

        // --------------------------------------------------------
        // Scenario 1: ex_stall_active
        // Description: When EX_Stall is asserted (and reset is not asserted),
        // all pipeline registers must hold their current values.
        // --------------------------------------------------------
        begin
            // Apply first set of inputs (Pattern A)
            @(negedge clock);
            apply_inputs(
                1'b1, 1'b1, 1'b1, 5'h1A, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                5'h0A, 5'h0B, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                32'hDEADBEEF, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                32'hAAAA5555, 32'h5555AAAA, 17'h1ABCD
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b0;

            // Clock in Pattern A
            @(posedge clock);
            #1; // Small delay to allow outputs to settle

            // Capture expected values (Pattern A outputs)
            capture_expected(
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );

            // Now apply a completely different set of inputs (Pattern B)
            // while asserting EX_Stall
            @(negedge clock);
            apply_inputs(
                1'b0, 1'b0, 1'b0, 5'h0F, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                5'h1C, 5'h1D, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                32'hCAFEBABE, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                32'h12345678, 32'h9ABCDEF0, 17'h0F0F0
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b1;  // Assert EX_Stall

            // Clock edge with EX_Stall asserted
            @(posedge clock);
            #1;

            // Check that outputs remain unchanged (Pattern A values)
            check_outputs(
                "ex_stall_active",
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );

            // Release EX_Stall and verify that Pattern B propagates
            @(negedge clock);
            EX_Stall = 1'b0;
            @(posedge clock);
            #1;

            // Now outputs should reflect Pattern B
            // Compute expected derived values for Pattern B
            // ID_SignExtImm = 17'h0F0F0, bit 16 = 0 => sign-extend to 32'h0000F0F0
            // EX_Rd = EX_SignExtImm[20:16] = 5'h1E
            // EX_Shamt = EX_SignExtImm[10:6] = 5'h0C
            // EX_LinkRegDst: EX_Link=0, EX_RegDst=0 => 2'b00
            check_outputs(
                "ex_stall_active_release",
                1'b0, 2'b00, 1'b0, 5'h0F, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                5'h1C, 5'h1D, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                32'hCAFEBABE, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                32'h12345678, 32'h9ABCDEF0, 32'h0000F0F0, 5'h1E, 5'h0C
            );
        end

        // Reset between scenarios
        apply_reset();

        // --------------------------------------------------------
        // Scenario 2: ex_stall_with_id_stall
        // Description: When both EX_Stall and ID_Stall are asserted,
        // the pipeline registers should still hold their current values.
        // ID_Stall should not override the EX_Stall hold behavior.
        // --------------------------------------------------------
        begin
            // Apply first set of inputs (Pattern C)
            @(negedge clock);
            apply_inputs(
                1'b1, 1'b0, 1'b1, 5'h10, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                5'h05, 5'h06, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                32'h11111111, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                32'h22222222, 32'h33333333, 17'h10000
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;

            // Capture expected values (Pattern C outputs)
            capture_expected(
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );

            // Apply different inputs with both EX_Stall and ID_Stall asserted
            @(negedge clock);
            apply_inputs(
                1'b0, 1'b1, 1'b0, 5'h1F, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1,
                1'b1, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1,
                5'h1E, 5'h1F, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1,
                32'hFFFFFFFF, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1,
                32'h44444444, 32'h55555555, 17'h0AAAA
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b1;  // Assert ID_Stall
            EX_Stall = 1'b1;  // Assert EX_Stall

            @(posedge clock);
            #1;

            // Check that outputs remain unchanged (Pattern C values)
            check_outputs(
                "ex_stall_with_id_stall",
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );
        end

        // Reset between scenarios
        apply_reset();

        // --------------------------------------------------------
        // Scenario 3: ex_stall_with_flush
        // Description: When both EX_Stall and ID_Flush are asserted,
        // the pipeline registers should still hold their current values.
        // EX_Stall should take priority over ID_Flush.
        // --------------------------------------------------------
        begin
            // Apply first set of inputs (Pattern D - all zeros to start clean)
            @(negedge clock);
            apply_inputs(
                1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                5'h00, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 32'h00000000, 17'h00000
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;

            // Apply a different pattern to establish non-zero state (Pattern E)
            @(negedge clock);
            apply_inputs(
                1'b1, 1'b1, 1'b1, 5'h1B, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                5'h0C, 5'h0D, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                32'hABCD1234, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                32'hF0F0F0F0, 32'h0F0F0F0F, 17'h1FFFE
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;

            // Capture expected values (Pattern E outputs)
            capture_expected(
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );

            // Apply different inputs with both EX_Stall and ID_Flush asserted
            @(negedge clock);
            apply_inputs(
                1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                5'h00, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 32'h00000000, 17'h00000
            );
            ID_Flush = 1'b1;  // Assert ID_Flush
            ID_Stall = 1'b0;
            EX_Stall = 1'b1;  // Assert EX_Stall

            @(posedge clock);
            #1;

            // Check that outputs remain unchanged (Pattern E values)
            // EX_Stall should prevent flush from taking effect
            check_outputs(
                "ex_stall_with_flush",
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );
        end

        // Reset between scenarios
        apply_reset();

        // --------------------------------------------------------
        // Scenario 4: stall_with_changed_operand
        // Description: When EX_Stall is asserted, changes to input operands
        // (ReadData1, ReadData2, SignExtImm) should not propagate to outputs.
        // The pipeline registers must hold their current values.
        // --------------------------------------------------------
        begin
            // Apply first set of inputs with specific operand values
            @(negedge clock);
            apply_inputs(
                1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                5'h03, 5'h04, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'hA5A5A5A5, 32'h5A5A5A5A, 17'h00055
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b0;

            @(posedge clock);
            #1;

            // Capture expected values
            capture_expected(
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );

            // Change only operand values while asserting EX_Stall
            @(negedge clock);
            // Keep control signals the same, but change data operands
            apply_inputs(
                1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                5'h03, 5'h04, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'hFFFFFFFF, 32'hEEEEEEEE, 17'h1AAAA  // Changed operands
            );
            ID_Flush = 1'b0;
            ID_Stall = 1'b0;
            EX_Stall = 1'b1;  // Assert EX_Stall

            @(posedge clock);
            #1;

            // Check that outputs remain unchanged (original operand values)
            check_outputs(
                "stall_with_changed_operand",
                exp_link, exp_linkregdst, exp_alusrcimm, exp_aluop,
                exp_movn, exp_movz, exp_llsc, exp_memread, exp_memwrite,
                exp_membyte, exp_memhalf, exp_memsignextend, exp_left, exp_right,
                exp_regwrite, exp_memtoreg, exp_reverseendian, exp_rs, exp_rt,
                exp_wantrsbyex, exp_needrsbyex, exp_wantrtbyex, exp_needrtbyex,
                exp_kernelmode, exp_restartpc, exp_isbds, exp_trap, exp_trapcond,
                exp_ex_canerr, exp_m_canerr, exp_readdata1, exp_readdata2,
                exp_signextimm, exp_rd, exp_shamt
            );

            // Verify that the held values are specifically the original operands
            if (EX_ReadData1 !== 32'hA5A5A5A5)
                $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData1 not held. Expected 32'hA5A5A5A5, got %h", EX_ReadData1);
            if (EX_ReadData2 !== 32'h5A5A5A5A)
                $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData2 not held. Expected 32'h5A5A5A5A, got %h", EX_ReadData2);
            // ID_SignExtImm = 17'h00055, bit 16 = 0 => sign-extend to 32'h00000055
            if (EX_SignExtImm !== 32'h00000055)
                $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: EX_SignExtImm not held. Expected 32'h00000055, got %h", EX_SignExtImm);
        end

        // All tests passed
        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end

endmodule

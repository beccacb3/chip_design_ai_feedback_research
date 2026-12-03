`timescale 1ns/1ps

module idex_stage_tb;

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

    integer checks = 0;

    // Independent reference registers.
    reg         r_Link, r_RegDst, r_ALUSrcImm, r_Movn, r_Movz, r_LLSC;
    reg  [4:0]  r_ALUOp, r_Rs, r_Rt;
    reg         r_MemRead, r_MemWrite, r_MemByte, r_MemHalf, r_MemSignExtend;
    reg         r_Left, r_Right, r_RegWrite, r_MemtoReg, r_ReverseEndian;
    reg         r_WantRs, r_NeedRs, r_WantRt, r_NeedRt, r_KernelMode;
    reg  [31:0] r_RestartPC, r_ReadData1, r_ReadData2;
    reg         r_IsBDS, r_Trap, r_TrapCond, r_EX_CanErr, r_M_CanErr;
    reg  [16:0] r_SignExtImm_pre;

    IDEX_Stage dut (
        .clock            (clock),
        .reset            (reset),
        .ID_Flush         (ID_Flush),
        .ID_Stall         (ID_Stall),
        .EX_Stall         (EX_Stall),
        .ID_Link          (ID_Link),
        .ID_RegDst        (ID_RegDst),
        .ID_ALUSrcImm     (ID_ALUSrcImm),
        .ID_ALUOp         (ID_ALUOp),
        .ID_Movn          (ID_Movn),
        .ID_Movz          (ID_Movz),
        .ID_LLSC          (ID_LLSC),
        .ID_MemRead       (ID_MemRead),
        .ID_MemWrite      (ID_MemWrite),
        .ID_MemByte       (ID_MemByte),
        .ID_MemHalf       (ID_MemHalf),
        .ID_MemSignExtend (ID_MemSignExtend),
        .ID_Left          (ID_Left),
        .ID_Right         (ID_Right),
        .ID_RegWrite      (ID_RegWrite),
        .ID_MemtoReg      (ID_MemtoReg),
        .ID_ReverseEndian (ID_ReverseEndian),
        .ID_Rs            (ID_Rs),
        .ID_Rt            (ID_Rt),
        .ID_WantRsByEX    (ID_WantRsByEX),
        .ID_NeedRsByEX    (ID_NeedRsByEX),
        .ID_WantRtByEX    (ID_WantRtByEX),
        .ID_NeedRtByEX    (ID_NeedRtByEX),
        .ID_KernelMode    (ID_KernelMode),
        .ID_RestartPC     (ID_RestartPC),
        .ID_IsBDS         (ID_IsBDS),
        .ID_Trap          (ID_Trap),
        .ID_TrapCond      (ID_TrapCond),
        .ID_EX_CanErr     (ID_EX_CanErr),
        .ID_M_CanErr      (ID_M_CanErr),
        .ID_ReadData1     (ID_ReadData1),
        .ID_ReadData2     (ID_ReadData2),
        .ID_SignExtImm    (ID_SignExtImm),
        .EX_Link          (EX_Link),
        .EX_LinkRegDst    (EX_LinkRegDst),
        .EX_ALUSrcImm     (EX_ALUSrcImm),
        .EX_ALUOp         (EX_ALUOp),
        .EX_Movn          (EX_Movn),
        .EX_Movz          (EX_Movz),
        .EX_LLSC          (EX_LLSC),
        .EX_MemRead       (EX_MemRead),
        .EX_MemWrite      (EX_MemWrite),
        .EX_MemByte       (EX_MemByte),
        .EX_MemHalf       (EX_MemHalf),
        .EX_MemSignExtend (EX_MemSignExtend),
        .EX_Left          (EX_Left),
        .EX_Right         (EX_Right),
        .EX_RegWrite      (EX_RegWrite),
        .EX_MemtoReg      (EX_MemtoReg),
        .EX_ReverseEndian (EX_ReverseEndian),
        .EX_Rs            (EX_Rs),
        .EX_Rt            (EX_Rt),
        .EX_WantRsByEX    (EX_WantRsByEX),
        .EX_NeedRsByEX    (EX_NeedRsByEX),
        .EX_WantRtByEX    (EX_WantRtByEX),
        .EX_NeedRtByEX    (EX_NeedRtByEX),
        .EX_KernelMode    (EX_KernelMode),
        .EX_RestartPC     (EX_RestartPC),
        .EX_IsBDS         (EX_IsBDS),
        .EX_Trap          (EX_Trap),
        .EX_TrapCond      (EX_TrapCond),
        .EX_EX_CanErr     (EX_EX_CanErr),
        .EX_M_CanErr      (EX_M_CanErr),
        .EX_ReadData1     (EX_ReadData1),
        .EX_ReadData2     (EX_ReadData2),
        .EX_SignExtImm    (EX_SignExtImm),
        .EX_Rd            (EX_Rd),
        .EX_Shamt         (EX_Shamt)
    );

    initial clock = 1'b0;
    always #5 clock = ~clock;

    task set_payload;
        input        link_i, regdst_i, alusrc_i;
        input [4:0]  aluop_i;
        input        memrd_i, memwr_i, regwr_i, trap_i, exerr_i, merr_i;
        input [31:0] pc_i, d1_i, d2_i;
        input [16:0] imm_i;
        input        misc_flag;
        begin
            ID_Link          = link_i;
            ID_RegDst        = regdst_i;
            ID_ALUSrcImm     = alusrc_i;
            ID_ALUOp         = aluop_i;
            ID_Movn          = misc_flag;
            ID_Movz          = ~misc_flag;
            ID_LLSC          = misc_flag;
            ID_MemRead       = memrd_i;
            ID_MemWrite      = memwr_i;
            ID_MemByte       = misc_flag;
            ID_MemHalf       = ~misc_flag;
            ID_MemSignExtend = misc_flag;
            ID_Left          = ~misc_flag;
            ID_Right         = misc_flag;
            ID_RegWrite      = regwr_i;
            ID_MemtoReg      = misc_flag;
            ID_ReverseEndian = ~misc_flag;
            ID_Rs            = d1_i[4:0];
            ID_Rt            = d2_i[4:0];
            ID_WantRsByEX    = regwr_i;
            ID_NeedRsByEX    = memrd_i;
            ID_WantRtByEX    = memwr_i;
            ID_NeedRtByEX    = trap_i;
            ID_KernelMode    = misc_flag;
            ID_RestartPC     = pc_i;
            ID_IsBDS         = ~misc_flag;
            ID_Trap          = trap_i;
            ID_TrapCond      = misc_flag;
            ID_EX_CanErr     = exerr_i;
            ID_M_CanErr      = merr_i;
            ID_ReadData1     = d1_i;
            ID_ReadData2     = d2_i;
            ID_SignExtImm    = imm_i;
        end
    endtask

    task step_and_verify;
        input rst_i, ex_st_i, id_st_i, id_fl_i;
        reg [31:0] exp_imm;
        reg [1:0]  exp_lrd;
        begin
            @(negedge clock);
            reset    = rst_i;
            EX_Stall = ex_st_i;
            ID_Stall = id_st_i;
            ID_Flush = id_fl_i;

            @(posedge clock);
            if (rst_i) begin
                r_Link = 0; r_RegDst = 0; r_ALUSrcImm = 0; r_ALUOp = 5'b0;
                r_Movn = 0; r_Movz = 0; r_LLSC = 0; r_MemRead = 0; r_MemWrite = 0;
                r_MemByte = 0; r_MemHalf = 0; r_MemSignExtend = 0; r_Left = 0; r_Right = 0;
                r_RegWrite = 0; r_MemtoReg = 0; r_ReverseEndian = 0; r_RestartPC = 32'b0;
                r_IsBDS = 0; r_Trap = 0; r_TrapCond = 0; r_EX_CanErr = 0; r_M_CanErr = 0;
                r_ReadData1 = 32'b0; r_ReadData2 = 32'b0; r_SignExtImm_pre = 17'b0;
                r_Rs = 5'b0; r_Rt = 5'b0; r_WantRs = 0; r_NeedRs = 0; r_WantRt = 0; r_NeedRt = 0;
                r_KernelMode = 0;
            end else if (!ex_st_i) begin
                r_Link           = ID_Link;
                r_RegDst         = ID_RegDst;
                r_ALUSrcImm      = ID_ALUSrcImm;
                r_ALUOp          = (id_st_i | id_fl_i) ? 5'b0 : ID_ALUOp;
                r_Movn           = ID_Movn;
                r_Movz           = ID_Movz;
                r_LLSC           = ID_LLSC;
                r_MemRead        = (id_st_i | id_fl_i) ? 1'b0 : ID_MemRead;
                r_MemWrite       = (id_st_i | id_fl_i) ? 1'b0 : ID_MemWrite;
                r_MemByte        = ID_MemByte;
                r_MemHalf        = ID_MemHalf;
                r_MemSignExtend  = ID_MemSignExtend;
                r_Left           = ID_Left;
                r_Right          = ID_Right;
                r_RegWrite       = (id_st_i | id_fl_i) ? 1'b0 : ID_RegWrite;
                r_MemtoReg       = ID_MemtoReg;
                r_ReverseEndian  = ID_ReverseEndian;
                r_RestartPC      = ID_RestartPC;
                r_IsBDS          = ID_IsBDS;
                r_Trap           = (id_st_i | id_fl_i) ? 1'b0 : ID_Trap;
                r_TrapCond       = ID_TrapCond;
                r_EX_CanErr      = (id_st_i | id_fl_i) ? 1'b0 : ID_EX_CanErr;
                r_M_CanErr       = (id_st_i | id_fl_i) ? 1'b0 : ID_M_CanErr;
                r_ReadData1      = ID_ReadData1;
                r_ReadData2      = ID_ReadData2;
                r_SignExtImm_pre = ID_SignExtImm;
                r_Rs             = ID_Rs;
                r_Rt             = ID_Rt;
                r_WantRs         = (id_st_i | id_fl_i) ? 1'b0 : ID_WantRsByEX;
                r_NeedRs         = (id_st_i | id_fl_i) ? 1'b0 : ID_NeedRsByEX;
                r_WantRt         = (id_st_i | id_fl_i) ? 1'b0 : ID_WantRtByEX;
                r_NeedRt         = (id_st_i | id_fl_i) ? 1'b0 : ID_NeedRtByEX;
                r_KernelMode     = ID_KernelMode;
            end

            #1;
            exp_imm = r_SignExtImm_pre[16] ? {15'h7fff, r_SignExtImm_pre} : {15'h0000, r_SignExtImm_pre};
            exp_lrd = r_Link ? 2'b10 : (r_RegDst ? 2'b01 : 2'b00);

            if (EX_Link !== r_Link || EX_LinkRegDst !== exp_lrd || EX_ALUSrcImm !== r_ALUSrcImm ||
                EX_ALUOp !== r_ALUOp || EX_Movn !== r_Movn || EX_Movz !== r_Movz ||
                EX_LLSC !== r_LLSC || EX_MemRead !== r_MemRead || EX_MemWrite !== r_MemWrite ||
                EX_MemByte !== r_MemByte || EX_MemHalf !== r_MemHalf ||
                EX_MemSignExtend !== r_MemSignExtend || EX_Left !== r_Left || EX_Right !== r_Right ||
                EX_RegWrite !== r_RegWrite || EX_MemtoReg !== r_MemtoReg ||
                EX_ReverseEndian !== r_ReverseEndian || EX_RestartPC !== r_RestartPC ||
                EX_IsBDS !== r_IsBDS || EX_Trap !== r_Trap || EX_TrapCond !== r_TrapCond ||
                EX_EX_CanErr !== r_EX_CanErr || EX_M_CanErr !== r_M_CanErr ||
                EX_ReadData1 !== r_ReadData1 || EX_ReadData2 !== r_ReadData2 ||
                EX_SignExtImm !== exp_imm || EX_Rs !== r_Rs || EX_Rt !== r_Rt ||
                EX_WantRsByEX !== r_WantRs || EX_NeedRsByEX !== r_NeedRs ||
                EX_WantRtByEX !== r_WantRt || EX_NeedRtByEX !== r_NeedRt ||
                EX_KernelMode !== r_KernelMode || EX_Rd !== exp_imm[15:11] || EX_Shamt !== exp_imm[10:6]) begin
                $fatal(1, "FAIL: pipeline mismatch (rst=%b ex_st=%b id_st=%b id_fl=%b ALUOp=%h/%h MemRd=%b/%b MemWr=%b/%b RegWr=%b/%b)",
                       rst_i, ex_st_i, id_st_i, id_fl_i,
                       EX_ALUOp, r_ALUOp, EX_MemRead, r_MemRead, EX_MemWrite, r_MemWrite, EX_RegWrite, r_RegWrite);
            end
            checks = checks + 1;
        end
    endtask

    initial begin
        set_payload(1, 1, 1, 5'h1F, 1, 1, 1, 1, 1, 1, 32'h8000_0004, 32'h1122_3344, 32'h5566_7788, 17'h1_ABCD, 1);

        // 1. Reset priority over EX_Stall and ID_Flush.
        step_and_verify(1, 0, 0, 0);
        step_and_verify(1, 1, 0, 0);
        step_and_verify(1, 0, 0, 1);

        // 2. Normal pass-through: positive nonzero immediate, rd_destination (Link=0, RegDst=1).
        set_payload(0, 1, 1, 5'h0A, 1, 0, 1, 0, 1, 1, 32'h0040_0010, 32'hAAAA_5555, 32'h1234_5678, 17'h0_5AC3, 1);
        step_and_verify(0, 0, 0, 0);

        // 3. Normal pass-through: negative immediate, link_operation (Link=1).
        set_payload(1, 0, 0, 5'h15, 0, 1, 1, 1, 0, 1, 32'h0040_0014, 32'hDEAD_BEEF, 32'hCAFE_BABE, 17'h1_8421, 0);
        step_and_verify(0, 0, 0, 0);

        // 4. EX_Stall holds state despite changed operands, ID_Stall, and ID_Flush.
        set_payload(0, 0, 1, 5'h1F, 1, 1, 0, 0, 1, 0, 32'h0040_0018, 32'h9999_8888, 32'h7777_6666, 17'h0_0000, 1);
        step_and_verify(0, 1, 0, 0);
        step_and_verify(0, 1, 1, 0);
        step_and_verify(0, 1, 0, 1);

        // 5. Normal pass-through: zero immediate, rt_destination (Link=0, RegDst=0).
        set_payload(0, 0, 0, 5'h03, 0, 0, 0, 0, 0, 0, 32'h0040_001C, 32'h0000_0001, 32'h0000_0002, 17'h0_0000, 0);
        step_and_verify(0, 0, 0, 0);

        // 6. ID_Stall only (ID_Flush=0) clears hazard-sensitive controls while capturing data.
        set_payload(0, 1, 1, 5'h1B, 1, 1, 1, 1, 1, 1, 32'h0040_0020, 32'h1357_2468, 32'h2468_1357, 17'h0_1234, 1);
        step_and_verify(0, 0, 1, 0);

        // 7. ID_Flush only (ID_Stall=0) clears hazard-sensitive controls while capturing data.
        set_payload(1, 0, 0, 5'h0E, 1, 1, 1, 1, 1, 1, 32'h0040_0024, 32'hFEDC_BA98, 32'h89AB_CDEF, 17'h1_FFFF, 0);
        step_and_verify(0, 0, 0, 1);

        // 8. Both ID_Stall and ID_Flush asserted together.
        set_payload(0, 1, 1, 5'h11, 1, 1, 1, 1, 1, 1, 32'h0040_0028, 32'h55AA_55AA, 32'hAA55_AA55, 17'h0_7FFF, 1);
        step_and_verify(0, 0, 1, 1);

        // 9. Recovery to normal pass-through after flush.
        step_and_verify(0, 0, 0, 0);

        $display("PASS: idex_stage reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: idex_stage reference testbench");
    end

endmodule

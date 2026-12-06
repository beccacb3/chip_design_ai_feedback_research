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

    // Task to apply reset and wait for outputs to settle
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);  // DUT samples reset=1
        @(posedge clock);  // DUT outputs update to zero
        reset = 1'b0;
    endtask

    // Task to wait for a positive clock edge and allow outputs to settle
    task automatic posedge_clock();
        @(posedge clock);
        #1; // small delay to avoid race conditions
    endtask

    // Task to set ID inputs with distinct values based on a seed
    task automatic set_distinct_id_inputs(int base);
        ID_Link         = (base % 2) == 0;
        ID_RegDst       = (base % 3) == 0;
        ID_ALUSrcImm    = (base % 4) == 0;
        ID_ALUOp        = 5'(base);
        ID_Movn         = (base % 5) == 0;
        ID_Movz         = (base % 6) == 0;
        ID_LLSC         = (base % 7) == 0;
        ID_MemRead      = (base % 8) == 0;
        ID_MemWrite     = (base % 9) == 0;
        ID_MemByte      = (base % 10) == 0;
        ID_MemHalf      = (base % 11) == 0;
        ID_MemSignExtend = (base % 12) == 0;
        ID_Left         = (base % 13) == 0;
        ID_Right        = (base % 14) == 0;
        ID_RegWrite     = (base % 15) == 0;
        ID_MemtoReg     = (base % 16) == 0;
        ID_ReverseEndian = (base % 17) == 0;
        ID_Rs           = 5'(base + 1);
        ID_Rt           = 5'(base + 2);
        ID_WantRsByEX   = (base % 18) == 0;
        ID_NeedRsByEX   = (base % 19) == 0;
        ID_WantRtByEX   = (base % 20) == 0;
        ID_NeedRtByEX   = (base % 21) == 0;
        ID_KernelMode   = (base % 22) == 0;
        ID_RestartPC    = 32'(base + 32'hA0000000);
        ID_IsBDS        = (base % 23) == 0;
        ID_Trap         = (base % 24) == 0;
        ID_TrapCond     = (base % 25) == 0;
        ID_EX_CanErr    = (base % 26) == 0;
        ID_M_CanErr     = (base % 27) == 0;
        ID_ReadData1    = 32'(base + 32'hDEAD0000);
        ID_ReadData2    = 32'(base + 32'hBEEF0000);
        ID_SignExtImm   = 17'(base + 17'h00000);
    endtask

    // Task to check all EX outputs against expected values
    task automatic check_ex_outputs(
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
        input string        check_tag
    );
        if (EX_Link !== exp_EX_Link)
            $fatal(1, "FAIL [%s]: EX_Link mismatch. Expected %b, got %b", check_tag, exp_EX_Link, EX_Link);
        if (EX_LinkRegDst !== exp_EX_LinkRegDst)
            $fatal(1, "FAIL [%s]: EX_LinkRegDst mismatch. Expected %b, got %b", check_tag, exp_EX_LinkRegDst, EX_LinkRegDst);
        if (EX_ALUSrcImm !== exp_EX_ALUSrcImm)
            $fatal(1, "FAIL [%s]: EX_ALUSrcImm mismatch. Expected %b, got %b", check_tag, exp_EX_ALUSrcImm, EX_ALUSrcImm);
        if (EX_ALUOp !== exp_EX_ALUOp)
            $fatal(1, "FAIL [%s]: EX_ALUOp mismatch. Expected %h, got %h", check_tag, exp_EX_ALUOp, EX_ALUOp);
        if (EX_Movn !== exp_EX_Movn)
            $fatal(1, "FAIL [%s]: EX_Movn mismatch. Expected %b, got %b", check_tag, exp_EX_Movn, EX_Movn);
        if (EX_Movz !== exp_EX_Movz)
            $fatal(1, "FAIL [%s]: EX_Movz mismatch. Expected %b, got %b", check_tag, exp_EX_Movz, EX_Movz);
        if (EX_LLSC !== exp_EX_LLSC)
            $fatal(1, "FAIL [%s]: EX_LLSC mismatch. Expected %b, got %b", check_tag, exp_EX_LLSC, EX_LLSC);
        if (EX_MemRead !== exp_EX_MemRead)
            $fatal(1, "FAIL [%s]: EX_MemRead mismatch. Expected %b, got %b", check_tag, exp_EX_MemRead, EX_MemRead);
        if (EX_MemWrite !== exp_EX_MemWrite)
            $fatal(1, "FAIL [%s]: EX_MemWrite mismatch. Expected %b, got %b", check_tag, exp_EX_MemWrite, EX_MemWrite);
        if (EX_MemByte !== exp_EX_MemByte)
            $fatal(1, "FAIL [%s]: EX_MemByte mismatch. Expected %b, got %b", check_tag, exp_EX_MemByte, EX_MemByte);
        if (EX_MemHalf !== exp_EX_MemHalf)
            $fatal(1, "FAIL [%s]: EX_MemHalf mismatch. Expected %b, got %b", check_tag, exp_EX_MemHalf, EX_MemHalf);
        if (EX_MemSignExtend !== exp_EX_MemSignExtend)
            $fatal(1, "FAIL [%s]: EX_MemSignExtend mismatch. Expected %b, got %b", check_tag, exp_EX_MemSignExtend, EX_MemSignExtend);
        if (EX_Left !== exp_EX_Left)
            $fatal(1, "FAIL [%s]: EX_Left mismatch. Expected %b, got %b", check_tag, exp_EX_Left, EX_Left);
        if (EX_Right !== exp_EX_Right)
            $fatal(1, "FAIL [%s]: EX_Right mismatch. Expected %b, got %b", check_tag, exp_EX_Right, EX_Right);
        if (EX_RegWrite !== exp_EX_RegWrite)
            $fatal(1, "FAIL [%s]: EX_RegWrite mismatch. Expected %b, got %b", check_tag, exp_EX_RegWrite, EX_RegWrite);
        if (EX_MemtoReg !== exp_EX_MemtoReg)
            $fatal(1, "FAIL [%s]: EX_MemtoReg mismatch. Expected %b, got %b", check_tag, exp_EX_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== exp_EX_ReverseEndian)
            $fatal(1, "FAIL [%s]: EX_ReverseEndian mismatch. Expected %b, got %b", check_tag, exp_EX_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== exp_EX_Rs)
            $fatal(1, "FAIL [%s]: EX_Rs mismatch. Expected %h, got %h", check_tag, exp_EX_Rs, EX_Rs);
        if (EX_Rt !== exp_EX_Rt)
            $fatal(1, "FAIL [%s]: EX_Rt mismatch. Expected %h, got %h", check_tag, exp_EX_Rt, EX_Rt);
        if (EX_WantRsByEX !== exp_EX_WantRsByEX)
            $fatal(1, "FAIL [%s]: EX_WantRsByEX mismatch. Expected %b, got %b", check_tag, exp_EX_WantRsByEX, EX_WantRsByEX);
        if (EX_NeedRsByEX !== exp_EX_NeedRsByEX)
            $fatal(1, "FAIL [%s]: EX_NeedRsByEX mismatch. Expected %b, got %b", check_tag, exp_EX_NeedRsByEX, EX_NeedRsByEX);
        if (EX_WantRtByEX !== exp_EX_WantRtByEX)
            $fatal(1, "FAIL [%s]: EX_WantRtByEX mismatch. Expected %b, got %b", check_tag, exp_EX_WantRtByEX, EX_WantRtByEX);
        if (EX_NeedRtByEX !== exp_EX_NeedRtByEX)
            $fatal(1, "FAIL [%s]: EX_NeedRtByEX mismatch. Expected %b, got %b", check_tag, exp_EX_NeedRtByEX, EX_NeedRtByEX);
        if (EX_KernelMode !== exp_EX_KernelMode)
            $fatal(1, "FAIL [%s]: EX_KernelMode mismatch. Expected %b, got %b", check_tag, exp_EX_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== exp_EX_RestartPC)
            $fatal(1, "FAIL [%s]: EX_RestartPC mismatch. Expected %h, got %h", check_tag, exp_EX_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== exp_EX_IsBDS)
            $fatal(1, "FAIL [%s]: EX_IsBDS mismatch. Expected %b, got %b", check_tag, exp_EX_IsBDS, EX_IsBDS);
        if (EX_Trap !== exp_EX_Trap)
            $fatal(1, "FAIL [%s]: EX_Trap mismatch. Expected %b, got %b", check_tag, exp_EX_Trap, EX_Trap);
        if (EX_TrapCond !== exp_EX_TrapCond)
            $fatal(1, "FAIL [%s]: EX_TrapCond mismatch. Expected %b, got %b", check_tag, exp_EX_TrapCond, EX_TrapCond);
        if (EX_EX_CanErr !== exp_EX_EX_CanErr)
            $fatal(1, "FAIL [%s]: EX_EX_CanErr mismatch. Expected %b, got %b", check_tag, exp_EX_EX_CanErr, EX_EX_CanErr);
        if (EX_M_CanErr !== exp_EX_M_CanErr)
            $fatal(1, "FAIL [%s]: EX_M_CanErr mismatch. Expected %b, got %b", check_tag, exp_EX_M_CanErr, EX_M_CanErr);
        if (EX_ReadData1 !== exp_EX_ReadData1)
            $fatal(1, "FAIL [%s]: EX_ReadData1 mismatch. Expected %h, got %h", check_tag, exp_EX_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== exp_EX_ReadData2)
            $fatal(1, "FAIL [%s]: EX_ReadData2 mismatch. Expected %h, got %h", check_tag, exp_EX_ReadData2, EX_ReadData2);
        if (EX_SignExtImm !== exp_EX_SignExtImm)
            $fatal(1, "FAIL [%s]: EX_SignExtImm mismatch. Expected %h, got %h", check_tag, exp_EX_SignExtImm, EX_SignExtImm);
        if (EX_Rd !== exp_EX_Rd)
            $fatal(1, "FAIL [%s]: EX_Rd mismatch. Expected %h, got %h", check_tag, exp_EX_Rd, EX_Rd);
        if (EX_Shamt !== exp_EX_Shamt)
            $fatal(1, "FAIL [%s]: EX_Shamt mismatch. Expected %h, got %h", check_tag, exp_EX_Shamt, EX_Shamt);
    endtask

    // Function to compute expected sign-extended immediate
    function automatic [31:0] compute_sign_ext_imm(input [16:0] imm);
        if (imm[16])
            compute_sign_ext_imm = {15'h7FFF, imm};
        else
            compute_sign_ext_imm = {15'h0000, imm};
    endfunction

    // Function to compute expected EX_LinkRegDst
    function automatic [1:0] compute_link_reg_dst(input logic link, input logic reg_dst);
        if (link)
            compute_link_reg_dst = 2'b10;
        else if (reg_dst)
            compute_link_reg_dst = 2'b01;
        else
            compute_link_reg_dst = 2'b00;
    endfunction

    // Function to compute expected EX_Rd from sign-extended immediate
    function automatic [4:0] compute_rd(input [31:0] sign_ext_imm);
        compute_rd = sign_ext_imm[15:11];
    endfunction

    // Function to compute expected EX_Shamt from sign-extended immediate
    function automatic [4:0] compute_shamt(input [31:0] sign_ext_imm);
        compute_shamt = sign_ext_imm[10:6];
    endfunction

    // ============================================================
    // Test procedures
    // ============================================================
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        init_id_inputs();

        // Apply initial reset and check initial state
        @(posedge clock);
        @(posedge clock);
        reset = 1'b0;

        // --------------------------------------------------------
        // [REQ_RESET] Test reset_active
        // --------------------------------------------------------
        begin
            // First, load non-zero values into pipeline
            set_distinct_id_inputs(10);
            posedge_clock();
            // Now apply reset and verify all outputs go to zero
            apply_reset();
            check_ex_outputs(
                1'b0, 2'b00, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'h00, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h00000000, 32'h00000000,
                32'h00000000, 5'h00, 5'h00,
                "REQ_RESET_reset_active"
            );
        end

        // --------------------------------------------------------
        // [REQ_RESET] Test reset_with_stall
        // --------------------------------------------------------
        begin
            // Load non-zero values first
            set_distinct_id_inputs(20);
            posedge_clock();
            // Now set stall signals and apply reset
            ID_Stall = 1'b1;
            EX_Stall = 1'b1;
            apply_reset();
            check_ex_outputs(
                1'b0, 2'b00, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'h00, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h00000000, 32'h00000000,
                32'h00000000, 5'h00, 5'h00,
                "REQ_RESET_reset_with_stall"
            );
            ID_Stall = 1'b0;
            EX_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_RESET] Test reset_with_flush
        // --------------------------------------------------------
        begin
            // Load non-zero values first
            set_distinct_id_inputs(30);
            posedge_clock();
            // Now set flush and apply reset
            ID_Flush = 1'b1;
            apply_reset();
            check_ex_outputs(
                1'b0, 2'b00, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'h00, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h00000000, 32'h00000000,
                32'h00000000, 5'h00, 5'h00,
                "REQ_RESET_reset_with_flush"
            );
            ID_Flush = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_NORMAL_PASS_THROUGH] Test normal_operation
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(100);
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_NORMAL_PASS_THROUGH_normal_operation"
            );
        end

        // --------------------------------------------------------
        // [REQ_NORMAL_PASS_THROUGH] Test normal_with_data
        // --------------------------------------------------------
        begin
            ID_ReadData1 = 32'h12345678;
            ID_ReadData2 = 32'h9ABCDEF0;
            ID_SignExtImm = 17'h0AAAA;
            ID_Link = 1'b0;
            ID_RegDst = 1'b1;
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_NORMAL_PASS_THROUGH_normal_with_data"
            );
        end

        // --------------------------------------------------------
        // [REQ_NORMAL_PASS_THROUGH] Test normal_with_control
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(200);
            ID_Link = 1'b1;
            ID_RegDst = 1'b0;
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_NORMAL_PASS_THROUGH_normal_with_control"
            );
        end

        // --------------------------------------------------------
        // [REQ_EX_STALL] Test ex_stall_active
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(50);
            posedge_clock(); // load initial values
            // Now change ID inputs and assert EX_Stall
            set_distinct_id_inputs(60);
            EX_Stall = 1'b1;
            posedge_clock();
            // Outputs should hold previous values (from base 50)
            check_ex_outputs(
                1'b0, compute_link_reg_dst(1'b0, 1'b0), 1'b0, 5'd50, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'd51, 5'd52, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'hA0000032, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'hDEAD0032, 32'hBEEF0032,
                compute_sign_ext_imm(17'd50),
                compute_rd(compute_sign_ext_imm(17'd50)),
                compute_shamt(compute_sign_ext_imm(17'd50)),
                "REQ_EX_STALL_ex_stall_active"
            );
            EX_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_EX_STALL] Test ex_stall_with_id_stall
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(70);
            posedge_clock(); // load initial values
            set_distinct_id_inputs(80);
            EX_Stall = 1'b1;
            ID_Stall = 1'b1;
            posedge_clock();
            // Outputs should hold previous values (from base 70)
            check_ex_outputs(
                1'b0, compute_link_reg_dst(1'b0, 1'b0), 1'b0, 5'd70, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'd71, 5'd72, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'hA0000046, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'hDEAD0046, 32'hBEEF0046,
                compute_sign_ext_imm(17'd70),
                compute_rd(compute_sign_ext_imm(17'd70)),
                compute_shamt(compute_sign_ext_imm(17'd70)),
                "REQ_EX_STALL_ex_stall_with_id_stall"
            );
            EX_Stall = 1'b0;
            ID_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_EX_STALL] Test ex_stall_with_flush
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(90);
            posedge_clock(); // load initial values
            set_distinct_id_inputs(100);
            EX_Stall = 1'b1;
            ID_Flush = 1'b1;
            posedge_clock();
            // Outputs should hold previous values (from base 90)
            check_ex_outputs(
                1'b0, compute_link_reg_dst(1'b0, 1'b0), 1'b0, 5'd90, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'd91, 5'd92, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'hA000005A, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'hDEAD005A, 32'hBEEF005A,
                compute_sign_ext_imm(17'd90),
                compute_rd(compute_sign_ext_imm(17'd90)),
                compute_shamt(compute_sign_ext_imm(17'd90)),
                "REQ_EX_STALL_ex_stall_with_flush"
            );
            EX_Stall = 1'b0;
            ID_Flush = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_EX_STALL] Test stall_with_changed_operand
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(110);
            posedge_clock(); // load initial values
            // Change only data operands
            ID_ReadData1 = 32'h11111111;
            ID_ReadData2 = 32'h22222222;
            ID_SignExtImm = 17'h15555;
            EX_Stall = 1'b1;
            posedge_clock();
            // Outputs should hold previous values (from base 110)
            check_ex_outputs(
                1'b0, compute_link_reg_dst(1'b0, 1'b0), 1'b0, 5'd110, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'd111, 5'd112, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                32'hA000006E, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'hDEAD006E, 32'hBEEF006E,
                compute_sign_ext_imm(17'd110),
                compute_rd(compute_sign_ext_imm(17'd110)),
                compute_shamt(compute_sign_ext_imm(17'd110)),
                "REQ_EX_STALL_stall_with_changed_operand"
            );
            EX_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] Test id_stall_active
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(120);
            posedge_clock(); // load initial values
            set_distinct_id_inputs(130);
            ID_Stall = 1'b1;
            posedge_clock();
            // According to spec: ALUOp, memory access, register write, trap, error,
            // and register-usage signals must be cleared to zero.
            // Other signals still capture ID stage inputs.
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, 5'h00, // ALUOp cleared
                ID_Movn, ID_Movz, ID_LLSC, 1'b0, // MemRead cleared
                1'b0, // MemWrite cleared
                1'b0, // MemByte cleared
                1'b0, // MemHalf cleared
                1'b0, // MemSignExtend cleared
                ID_Left, ID_Right, 1'b0, // RegWrite cleared
                ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt,
                1'b0, // WantRsByEX cleared
                1'b0, // NeedRsByEX cleared
                1'b0, // WantRtByEX cleared
                1'b0, // NeedRtByEX cleared
                ID_KernelMode, ID_RestartPC, ID_IsBDS,
                1'b0, // Trap cleared
                1'b0, // TrapCond cleared
                1'b0, // EX_CanErr cleared
                1'b0, // M_CanErr cleared
                ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_ID_STALL_OR_FLUSH_id_stall_active"
            );
            ID_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] Test id_flush_active
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(140);
            posedge_clock(); // load initial values
            set_distinct_id_inputs(150);
            ID_Flush = 1'b1;
            posedge_clock();
            // Same clearing behavior as ID_Stall
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, 5'h00,
                ID_Movn, ID_Movz, ID_LLSC, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_Left, ID_Right, 1'b0, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_ID_STALL_OR_FLUSH_id_flush_active"
            );
            ID_Flush = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] Test id_stall_with_aluop
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(160);
            posedge_clock(); // load initial values
            ID_ALUOp = 5'h1F;
            ID_Stall = 1'b1;
            posedge_clock();
            // ALUOp should be cleared
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, 5'h00,
                ID_Movn, ID_Movz, ID_LLSC, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_Left, ID_Right, 1'b0, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_ID_STALL_OR_FLUSH_id_stall_with_aluop"
            );
            ID_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] Test id_flush_with_memread
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(170);
            posedge_clock(); // load initial values
            ID_MemRead = 1'b1;
            ID_Flush = 1'b1;
            posedge_clock();
            // MemRead should be cleared
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, 5'h00,
                ID_Movn, ID_Movz, ID_LLSC, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_Left, ID_Right, 1'b0, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_ID_STALL_OR_FLUSH_id_flush_with_memread"
            );
            ID_Flush = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] Test stall_with_register_write
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(180);
            posedge_clock(); // load initial values
            ID_RegWrite = 1'b1;
            ID_Stall = 1'b1;
            posedge_clock();
            // RegWrite should be cleared
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, 5'h00,
                ID_Movn, ID_Movz, ID_LLSC, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_Left, ID_Right, 1'b0, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_ID_STALL_OR_FLUSH_stall_with_register_write"
            );
            ID_Stall = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_ID_STALL_OR_FLUSH] Test flush_with_memory_write
        // --------------------------------------------------------
        begin
            set_distinct_id_inputs(190);
            posedge_clock(); // load initial values
            ID_MemWrite = 1'b1;
            ID_Flush = 1'b1;
            posedge_clock();
            // MemWrite should be cleared
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, 5'h00,
                ID_Movn, ID_Movz, ID_LLSC, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_Left, ID_Right, 1'b0, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, 1'b0, 1'b0, 1'b0, 1'b0,
                ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_ID_STALL_OR_FLUSH_flush_with_memory_write"
            );
            ID_Flush = 1'b0;
        end

        // --------------------------------------------------------
        // [REQ_SIGN_EXTEND_IMMEDIATE] Test positive_immediate
        // --------------------------------------------------------
        begin
            ID_SignExtImm = 17'h0AAAA; // bit 16 = 0
            ID_Link = 1'b0;
            ID_RegDst = 1'b0;
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                32'h0000AAAA,
                compute_rd(32'h0000AAAA),
                compute_shamt(32'h0000AAAA),
                "REQ_SIGN_EXTEND_IMMEDIATE_positive_immediate"
            );
        end

        // --------------------------------------------------------
        // [REQ_SIGN_EXTEND_IMMEDIATE] Test negative_immediate
        // --------------------------------------------------------
        begin
            ID_SignExtImm = 17'h1AAAA; // bit 16 = 1
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                32'hFFFFAAAA,
                compute_rd(32'hFFFFAAAA),
                compute_shamt(32'hFFFFAAAA),
                "REQ_SIGN_EXTEND_IMMEDIATE_negative_immediate"
            );
        end

        // --------------------------------------------------------
        // [REQ_SIGN_EXTEND_IMMEDIATE] Test zero_immediate
        // --------------------------------------------------------
        begin
            ID_SignExtImm = 17'h00000;
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                32'h00000000,
                compute_rd(32'h00000000),
                compute_shamt(32'h00000000),
                "REQ_SIGN_EXTEND_IMMEDIATE_zero_immediate"
            );
        end

        // --------------------------------------------------------
        // [REQ_LINK_REG_DST] Test link_operation
        // --------------------------------------------------------
        begin
            ID_Link = 1'b1;
            ID_RegDst = 1'b0; // should be overridden by link
            posedge_clock();
            check_ex_outputs(
                ID_Link, 2'b10, ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_LINK_REG_DST_link_operation"
            );
        end

        // --------------------------------------------------------
        // [REQ_LINK_REG_DST] Test rd_destination
        // --------------------------------------------------------
        begin
            ID_Link = 1'b0;
            ID_RegDst = 1'b1;
            posedge_clock();
            check_ex_outputs(
                ID_Link, 2'b01, ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_LINK_REG_DST_rd_destination"
            );
        end

        // --------------------------------------------------------
        // [REQ_LINK_REG_DST] Test rt_destination
        // --------------------------------------------------------
        begin
            ID_Link = 1'b0;
            ID_RegDst = 1'b0;
            posedge_clock();
            check_ex_outputs(
                ID_Link, 2'b00, ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                compute_sign_ext_imm(ID_SignExtImm),
                compute_rd(compute_sign_ext_imm(ID_SignExtImm)),
                compute_shamt(compute_sign_ext_imm(ID_SignExtImm)),
                "REQ_LINK_REG_DST_rt_destination"
            );
        end

        // --------------------------------------------------------
        // [REQ_EXTRACT_FIELDS] Test rd_field_nonzero
        // --------------------------------------------------------
        begin
            ID_SignExtImm = 17'h0F1E0; // bits[15:11] = 0F, bits[10:6] = 0E
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                32'h0000F1E0,
                5'h0F,
                5'h0E,
                "REQ_EXTRACT_FIELDS_rd_field_nonzero"
            );
        end

        // --------------------------------------------------------
        // [REQ_EXTRACT_FIELDS] Test shamt_field_nonzero
        // --------------------------------------------------------
        begin
            ID_SignExtImm = 17'h003E0; // bits[15:11] = 00, bits[10:6] = 1F
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                32'h000003E0,
                5'h00,
                5'h1F,
                "REQ_EXTRACT_FIELDS_shamt_field_nonzero"
            );
        end

        // --------------------------------------------------------
        // [REQ_EXTRACT_FIELDS] Test both_fields_zero
        // --------------------------------------------------------
        begin
            ID_SignExtImm = 17'h00000;
            posedge_clock();
            check_ex_outputs(
                ID_Link, compute_link_reg_dst(ID_Link, ID_RegDst), ID_ALUSrcImm, ID_ALUOp,
                ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
                ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian,
                ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX,
                ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr,
                ID_M_CanErr, ID_ReadData1, ID_ReadData2,
                32'h00000000,
                5'h00,
                5'h00,
                "REQ_EXTRACT_FIELDS_both_fields_zero"
            );
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

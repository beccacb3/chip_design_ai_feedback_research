module tb_REQ_ID_STALL_OR_FLUSH;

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

    // Task to apply reset
    task apply_reset();
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to initialize all ID inputs to non-zero values
    task set_id_inputs_nonzero();
        ID_Link         <= 1'b1;
        ID_RegDst       <= 1'b1;
        ID_ALUSrcImm    <= 1'b1;
        ID_ALUOp        <= 5'h1F;
        ID_Movn         <= 1'b1;
        ID_Movz         <= 1'b1;
        ID_LLSC         <= 1'b1;
        ID_MemRead      <= 1'b1;
        ID_MemWrite     <= 1'b1;
        ID_MemByte      <= 1'b1;
        ID_MemHalf      <= 1'b1;
        ID_MemSignExtend<= 1'b1;
        ID_Left         <= 1'b1;
        ID_Right        <= 1'b1;
        ID_RegWrite     <= 1'b1;
        ID_MemtoReg     <= 1'b1;
        ID_ReverseEndian<= 1'b1;
        ID_Rs           <= 5'h1F;
        ID_Rt           <= 5'h1F;
        ID_WantRsByEX   <= 1'b1;
        ID_NeedRsByEX   <= 1'b1;
        ID_WantRtByEX   <= 1'b1;
        ID_NeedRtByEX   <= 1'b1;
        ID_KernelMode   <= 1'b1;
        ID_RestartPC    <= 32'hFFFFFFFF;
        ID_IsBDS        <= 1'b1;
        ID_Trap         <= 1'b1;
        ID_TrapCond     <= 1'b1;
        ID_EX_CanErr    <= 1'b1;
        ID_M_CanErr     <= 1'b1;
        ID_ReadData1    <= 32'hFFFFFFFF;
        ID_ReadData2    <= 32'hFFFFFFFF;
        ID_SignExtImm   <= 17'h1FFFF;
    endtask

    // Task to set all control inputs to zero
    task set_control_zero();
        ID_Flush  <= 1'b0;
        ID_Stall  <= 1'b0;
        EX_Stall  <= 1'b0;
    endtask

    // Task to wait one clock cycle and check outputs
    task wait_cycle_and_check(
        input logic [4:0]  exp_ALUOp,
        input logic        exp_MemRead,
        input logic        exp_MemWrite,
        input logic        exp_MemByte,
        input logic        exp_MemHalf,
        input logic        exp_MemSignExtend,
        input logic        exp_Left,
        input logic        exp_Right,
        input logic        exp_RegWrite,
        input logic        exp_MemtoReg,
        input logic        exp_ReverseEndian,
        input logic        exp_Movn,
        input logic        exp_Movz,
        input logic        exp_LLSC,
        input logic        exp_Trap,
        input logic        exp_TrapCond,
        input logic        exp_EX_CanErr,
        input logic        exp_M_CanErr,
        input logic        exp_WantRsByEX,
        input logic        exp_NeedRsByEX,
        input logic        exp_WantRtByEX,
        input logic        exp_NeedRtByEX,
        input logic        exp_KernelMode,
        input logic        exp_IsBDS,
        input logic        exp_Link,
        input logic        exp_ALUSrcImm,
        input logic [4:0]  exp_Rs,
        input logic [4:0]  exp_Rt,
        input logic [31:0] exp_RestartPC,
        input logic [31:0] exp_ReadData1,
        input logic [31:0] exp_ReadData2,
        input logic [31:0] exp_SignExtImm,
        input logic [4:0]  exp_Rd,
        input logic [4:0]  exp_Shamt,
        input logic [1:0]  exp_LinkRegDst
    );
        @(posedge clock);
        #1; // small delay to avoid race conditions

        if (EX_ALUOp !== exp_ALUOp)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUOp mismatch: got %b, expected %b", EX_ALUOp, exp_ALUOp);
        if (EX_MemRead !== exp_MemRead)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemRead mismatch: got %b, expected %b", EX_MemRead, exp_MemRead);
        if (EX_MemWrite !== exp_MemWrite)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemWrite mismatch: got %b, expected %b", EX_MemWrite, exp_MemWrite);
        if (EX_MemByte !== exp_MemByte)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemByte mismatch: got %b, expected %b", EX_MemByte, exp_MemByte);
        if (EX_MemHalf !== exp_MemHalf)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemHalf mismatch: got %b, expected %b", EX_MemHalf, exp_MemHalf);
        if (EX_MemSignExtend !== exp_MemSignExtend)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemSignExtend mismatch: got %b, expected %b", EX_MemSignExtend, exp_MemSignExtend);
        if (EX_Left !== exp_Left)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Left mismatch: got %b, expected %b", EX_Left, exp_Left);
        if (EX_Right !== exp_Right)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Right mismatch: got %b, expected %b", EX_Right, exp_Right);
        if (EX_RegWrite !== exp_RegWrite)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite mismatch: got %b, expected %b", EX_RegWrite, exp_RegWrite);
        if (EX_MemtoReg !== exp_MemtoReg)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemtoReg mismatch: got %b, expected %b", EX_MemtoReg, exp_MemtoReg);
        if (EX_ReverseEndian !== exp_ReverseEndian)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReverseEndian mismatch: got %b, expected %b", EX_ReverseEndian, exp_ReverseEndian);
        if (EX_Movn !== exp_Movn)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Movn mismatch: got %b, expected %b", EX_Movn, exp_Movn);
        if (EX_Movz !== exp_Movz)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Movz mismatch: got %b, expected %b", EX_Movz, exp_Movz);
        if (EX_LLSC !== exp_LLSC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_LLSC mismatch: got %b, expected %b", EX_LLSC, exp_LLSC);
        if (EX_Trap !== exp_Trap)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Trap mismatch: got %b, expected %b", EX_Trap, exp_Trap);
        if (EX_TrapCond !== exp_TrapCond)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_TrapCond mismatch: got %b, expected %b", EX_TrapCond, exp_TrapCond);
        if (EX_EX_CanErr !== exp_EX_CanErr)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_EX_CanErr mismatch: got %b, expected %b", EX_EX_CanErr, exp_EX_CanErr);
        if (EX_M_CanErr !== exp_M_CanErr)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_M_CanErr mismatch: got %b, expected %b", EX_M_CanErr, exp_M_CanErr);
        if (EX_WantRsByEX !== exp_WantRsByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_WantRsByEX mismatch: got %b, expected %b", EX_WantRsByEX, exp_WantRsByEX);
        if (EX_NeedRsByEX !== exp_NeedRsByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_NeedRsByEX mismatch: got %b, expected %b", EX_NeedRsByEX, exp_NeedRsByEX);
        if (EX_WantRtByEX !== exp_WantRtByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_WantRtByEX mismatch: got %b, expected %b", EX_WantRtByEX, exp_WantRtByEX);
        if (EX_NeedRtByEX !== exp_NeedRtByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_NeedRtByEX mismatch: got %b, expected %b", EX_NeedRtByEX, exp_NeedRtByEX);
        if (EX_KernelMode !== exp_KernelMode)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_KernelMode mismatch: got %b, expected %b", EX_KernelMode, exp_KernelMode);
        if (EX_IsBDS !== exp_IsBDS)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_IsBDS mismatch: got %b, expected %b", EX_IsBDS, exp_IsBDS);
        if (EX_Link !== exp_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Link mismatch: got %b, expected %b", EX_Link, exp_Link);
        if (EX_ALUSrcImm !== exp_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUSrcImm mismatch: got %b, expected %b", EX_ALUSrcImm, exp_ALUSrcImm);
        if (EX_Rs !== exp_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Rs mismatch: got %b, expected %b", EX_Rs, exp_Rs);
        if (EX_Rt !== exp_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Rt mismatch: got %b, expected %b", EX_Rt, exp_Rt);
        if (EX_RestartPC !== exp_RestartPC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RestartPC mismatch: got %h, expected %h", EX_RestartPC, exp_RestartPC);
        if (EX_ReadData1 !== exp_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 mismatch: got %h, expected %h", EX_ReadData1, exp_ReadData1);
        if (EX_ReadData2 !== exp_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData2 mismatch: got %h, expected %h", EX_ReadData2, exp_ReadData2);
        if (EX_SignExtImm !== exp_SignExtImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_SignExtImm mismatch: got %h, expected %h", EX_SignExtImm, exp_SignExtImm);
        if (EX_Rd !== exp_Rd)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Rd mismatch: got %b, expected %b", EX_Rd, exp_Rd);
        if (EX_Shamt !== exp_Shamt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Shamt mismatch: got %b, expected %b", EX_Shamt, exp_Shamt);
        if (EX_LinkRegDst !== exp_LinkRegDst)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_LinkRegDst mismatch: got %b, expected %b", EX_LinkRegDst, exp_LinkRegDst);
    endtask

    // Helper function to compute expected SignExtImm
    function automatic [31:0] compute_sign_ext_imm(input [16:0] imm);
        compute_sign_ext_imm = {{15{imm[16]}}, imm};
    endfunction

    // Helper function to compute expected Rd and Shamt
    function automatic [4:0] compute_rd(input [31:0] sign_ext_imm);
        compute_rd = sign_ext_imm[15:11];
    endfunction

    function automatic [4:0] compute_shamt(input [31:0] sign_ext_imm);
        compute_shamt = sign_ext_imm[10:6];
    endfunction

    // Helper function to compute expected LinkRegDst
    function automatic [1:0] compute_link_reg_dst(input logic link, input logic reg_dst);
        if (link)
            compute_link_reg_dst = 2'b10;
        else if (reg_dst)
            compute_link_reg_dst = 2'b01;
        else
            compute_link_reg_dst = 2'b00;
    endfunction

    // Test scenarios
    initial begin
        // Initialize clock and control signals
        clock = 0;
        reset = 1;
        set_control_zero();
        set_id_inputs_nonzero();

        // Apply reset
        apply_reset();

        // After reset, verify all outputs are zero
        @(posedge clock);
        #1;
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_ALUOp not zero");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_MemRead not zero");
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_MemWrite not zero");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_RegWrite not zero");
        if (EX_Trap !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_Trap not zero");
        if (EX_TrapCond !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_TrapCond not zero");
        if (EX_EX_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_EX_CanErr not zero");
        if (EX_M_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_M_CanErr not zero");
        if (EX_WantRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_WantRsByEX not zero");
        if (EX_NeedRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_NeedRsByEX not zero");
        if (EX_WantRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_WantRtByEX not zero");
        if (EX_NeedRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_NeedRtByEX not zero");
        if (EX_KernelMode !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_KernelMode not zero");
        if (EX_IsBDS !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] After reset, EX_IsBDS not zero");

        // =============================================
        // Scenario: id_stall_active
        // =============================================
        $display("Running: id_stall_active");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_Stall <= 1'b1;
        @(posedge clock);
        #1;
        // All control signals that should be cleared
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ALUOp not zero");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemRead not zero");
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemWrite not zero");
        if (EX_MemByte !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemByte not zero");
        if (EX_MemHalf !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemHalf not zero");
        if (EX_MemSignExtend !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemSignExtend not zero");
        if (EX_Left !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Left not zero");
        if (EX_Right !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Right not zero");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_RegWrite not zero");
        if (EX_MemtoReg !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemtoReg not zero");
        if (EX_ReverseEndian !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ReverseEndian not zero");
        if (EX_Movn !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Movn not zero");
        if (EX_Movz !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Movz not zero");
        if (EX_LLSC !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_LLSC not zero");
        if (EX_Trap !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Trap not zero");
        if (EX_TrapCond !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_TrapCond not zero");
        if (EX_EX_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_EX_CanErr not zero");
        if (EX_M_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_M_CanErr not zero");
        if (EX_WantRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_WantRsByEX not zero");
        if (EX_NeedRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_NeedRsByEX not zero");
        if (EX_WantRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_WantRtByEX not zero");
        if (EX_NeedRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_NeedRtByEX not zero");
        if (EX_KernelMode !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_KernelMode not zero");
        if (EX_IsBDS !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_IsBDS not zero");
        // Other signals should capture ID inputs
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ALUSrcImm mismatch");
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Rs mismatch");
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Rt mismatch");
        if (EX_RestartPC !== ID_RestartPC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_RestartPC mismatch");
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ReadData2 mismatch");
        if (EX_SignExtImm !== compute_sign_ext_imm(ID_SignExtImm))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_SignExtImm mismatch");
        if (EX_Rd !== compute_rd(compute_sign_ext_imm(ID_SignExtImm)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Rd mismatch");
        if (EX_Shamt !== compute_shamt(compute_sign_ext_imm(ID_SignExtImm)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Shamt mismatch");
        if (EX_LinkRegDst !== compute_link_reg_dst(ID_Link, ID_RegDst))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_LinkRegDst mismatch");

        // =============================================
        // Scenario: id_flush_active
        // =============================================
        $display("Running: id_flush_active");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_Flush <= 1'b1;
        @(posedge clock);
        #1;
        // All control signals that should be cleared
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_ALUOp not zero");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemRead not zero");
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemWrite not zero");
        if (EX_MemByte !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemByte not zero");
        if (EX_MemHalf !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemHalf not zero");
        if (EX_MemSignExtend !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemSignExtend not zero");
        if (EX_Left !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Left not zero");
        if (EX_Right !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Right not zero");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_RegWrite not zero");
        if (EX_MemtoReg !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemtoReg not zero");
        if (EX_ReverseEndian !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_ReverseEndian not zero");
        if (EX_Movn !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Movn not zero");
        if (EX_Movz !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Movz not zero");
        if (EX_LLSC !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_LLSC not zero");
        if (EX_Trap !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Trap not zero");
        if (EX_TrapCond !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_TrapCond not zero");
        if (EX_EX_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_EX_CanErr not zero");
        if (EX_M_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_M_CanErr not zero");
        if (EX_WantRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_WantRsByEX not zero");
        if (EX_NeedRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_NeedRsByEX not zero");
        if (EX_WantRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_WantRtByEX not zero");
        if (EX_NeedRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_NeedRtByEX not zero");
        if (EX_KernelMode !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_KernelMode not zero");
        if (EX_IsBDS !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_IsBDS not zero");
        // Other signals should capture ID inputs
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_ALUSrcImm mismatch");
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Rs mismatch");
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Rt mismatch");
        if (EX_RestartPC !== ID_RestartPC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_RestartPC mismatch");
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_ReadData2 mismatch");
        if (EX_SignExtImm !== compute_sign_ext_imm(ID_SignExtImm))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_SignExtImm mismatch");
        if (EX_Rd !== compute_rd(compute_sign_ext_imm(ID_SignExtImm)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Rd mismatch");
        if (EX_Shamt !== compute_shamt(compute_sign_ext_imm(ID_SignExtImm)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Shamt mismatch");
        if (EX_LinkRegDst !== compute_link_reg_dst(ID_Link, ID_RegDst))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_LinkRegDst mismatch");

        // =============================================
        // Scenario: id_stall_with_aluop
        // =============================================
        $display("Running: id_stall_with_aluop");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_ALUOp <= 5'b10101; // specific ALUOp
        ID_Stall <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_ALUOp not zero");
        // Other cleared signals check
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_MemRead not zero");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_RegWrite not zero");
        // Non-cleared signals should capture
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_Link mismatch");
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_Rs mismatch");
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_ReadData1 mismatch");

        // =============================================
        // Scenario: id_flush_with_memread
        // =============================================
        $display("Running: id_flush_with_memread");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_MemRead <= 1'b1;
        ID_Flush <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_MemRead not zero");
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_ALUOp not zero");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_RegWrite not zero");
        // Non-cleared signals should capture
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_Link mismatch");
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_Rt mismatch");
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_ReadData2 mismatch");

        // =============================================
        // Scenario: stall_with_register_write
        // =============================================
        $display("Running: stall_with_register_write");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_RegWrite <= 1'b1;
        ID_Stall <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_RegWrite not zero");
        if (EX_MemtoReg !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_MemtoReg not zero");
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_ALUOp not zero");
        // Non-cleared signals should capture
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_Link mismatch");
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_Rs mismatch");
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_ReadData1 mismatch");

        // =============================================
        // Scenario: flush_with_memory_write
        // =============================================
        $display("Running: flush_with_memory_write");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_MemWrite <= 1'b1;
        ID_Flush <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_MemWrite not zero");
        if (EX_MemByte !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_MemByte not zero");
        if (EX_MemHalf !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_MemHalf not zero");
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_ALUOp not zero");
        // Non-cleared signals should capture
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_Link mismatch");
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_Rt mismatch");
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_ReadData2 mismatch");

        // =============================================
        // Additional corner case: ID_Stall with EX_Stall asserted (should not clear)
        // =============================================
        $display("Running: id_stall_with_ex_stall");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_Stall <= 1'b1;
        EX_Stall <= 1'b1;
        @(posedge clock);
        #1;
        // When EX_Stall is asserted, pipeline registers should hold previous values
        // Since previous state was from flush_with_memory_write, we expect those values
        // But we need to verify that the clear did NOT happen
        // Actually, the spec says: "When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted)"
        // So with EX_Stall asserted, the clear should NOT happen.
        // We'll set up a known state first, then apply ID_Stall with EX_Stall
        // First, get a known non-zero state
        set_id_inputs_nonzero();
        set_control_zero();
        @(posedge clock);
        #1;
        // Now apply ID_Stall with EX_Stall
        ID_Stall <= 1'b1;
        EX_Stall <= 1'b1;
        @(posedge clock);
        #1;
        // The outputs should remain as they were (non-zero from previous cycle)
        if (EX_ALUOp === 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_ex_stall: EX_ALUOp was cleared but should not be");
        if (EX_MemRead === 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_ex_stall: EX_MemRead was cleared but should not be");
        if (EX_RegWrite === 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_ex_stall: EX_RegWrite was cleared but should not be");

        // =============================================
        // Additional corner case: ID_Flush with EX_Stall asserted (should not clear)
        // =============================================
        $display("Running: id_flush_with_ex_stall");
        set_id_inputs_nonzero();
        set_control_zero();
        @(posedge clock);
        #1;
        ID_Flush <= 1'b1;
        EX_Stall <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_ALUOp === 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_ex_stall: EX_ALUOp was cleared but should not be");
        if (EX_MemRead === 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_ex_stall: EX_MemRead was cleared but should not be");
        if (EX_RegWrite === 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_ex_stall: EX_RegWrite was cleared but should not be");

        // =============================================
        // Additional corner case: ID_Stall with reset asserted (should clear due to reset)
        // =============================================
        $display("Running: id_stall_with_reset");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_Stall <= 1'b1;
        reset <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_reset: EX_ALUOp not zero after reset");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_reset: EX_MemRead not zero after reset");
        reset <= 1'b0;

        // =============================================
        // Additional corner case: ID_Flush with reset asserted (should clear due to reset)
        // =============================================
        $display("Running: id_flush_with_reset");
        set_id_inputs_nonzero();
        set_control_zero();
        ID_Flush <= 1'b1;
        reset <= 1'b1;
        @(posedge clock);
        #1;
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_reset: EX_ALUOp not zero after reset");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_reset: EX_MemRead not zero after reset");
        reset <= 1'b0;

        // =============================================
        // Verify normal operation (no stall, no flush) captures all signals
        // =============================================
        $display("Running: normal_operation");
        set_id_inputs_nonzero();
        set_control_zero();
        @(posedge clock);
        #1;
        if (EX_ALUOp !== ID_ALUOp)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_ALUOp mismatch");
        if (EX_MemRead !== ID_MemRead)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_MemRead mismatch");
        if (EX_MemWrite !== ID_MemWrite)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_MemWrite mismatch");
        if (EX_RegWrite !== ID_RegWrite)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_RegWrite mismatch");
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_Link mismatch");
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_Rs mismatch");
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_Rt mismatch");
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_ReadData2 mismatch");
        if (EX_SignExtImm !== compute_sign_ext_imm(ID_SignExtImm))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_SignExtImm mismatch");
        if (EX_Rd !== compute_rd(compute_sign_ext_imm(ID_SignExtImm)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_Rd mismatch");
        if (EX_Shamt !== compute_shamt(compute_sign_ext_imm(ID_SignExtImm)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_Shamt mismatch");
        if (EX_LinkRegDst !== compute_link_reg_dst(ID_Link, ID_RegDst))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_operation: EX_LinkRegDst mismatch");

        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end

endmodule

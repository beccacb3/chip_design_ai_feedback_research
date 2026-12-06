`timescale 1ns / 1ps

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

    // Task to initialize all ID inputs to a known non-zero pattern
    task automatic init_id_inputs;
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
        ID_MemSignExtend= 1'b1;
        ID_Left         = 1'b1;
        ID_Right        = 1'b1;
        ID_RegWrite     = 1'b1;
        ID_MemtoReg     = 1'b1;
        ID_ReverseEndian= 1'b1;
        ID_Rs           = 5'h1F;
        ID_Rt           = 5'h1E;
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
        ID_ReadData1    = 32'hAAAA5555;
        ID_ReadData2    = 32'h5555AAAA;
        ID_SignExtImm   = 17'h1ABCD;
    endtask

    // Task to apply reset
    task automatic apply_reset;
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to check that the "cleared" group is zero (for flush scenarios)
    task automatic check_cleared_group_zero;
        input string scenario;
        if (EX_ALUOp != 5'h00)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ALUOp should be 0, got %h", scenario, EX_ALUOp);
        if (EX_MemRead != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemRead should be 0, got %b", scenario, EX_MemRead);
        if (EX_MemWrite != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemWrite should be 0, got %b", scenario, EX_MemWrite);
        if (EX_MemByte != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemByte should be 0, got %b", scenario, EX_MemByte);
        if (EX_MemHalf != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemHalf should be 0, got %b", scenario, EX_MemHalf);
        if (EX_MemSignExtend != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemSignExtend should be 0, got %b", scenario, EX_MemSignExtend);
        if (EX_RegWrite != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_RegWrite should be 0, got %b", scenario, EX_RegWrite);
        if (EX_Trap != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Trap should be 0, got %b", scenario, EX_Trap);
        if (EX_TrapCond != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_TrapCond should be 0, got %b", scenario, EX_TrapCond);
        if (EX_EX_CanErr != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_EX_CanErr should be 0, got %b", scenario, EX_EX_CanErr);
        if (EX_M_CanErr != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_M_CanErr should be 0, got %b", scenario, EX_M_CanErr);
        if (EX_WantRsByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_WantRsByEX should be 0, got %b", scenario, EX_WantRsByEX);
        if (EX_NeedRsByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRsByEX should be 0, got %b", scenario, EX_NeedRsByEX);
        if (EX_WantRtByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_WantRtByEX should be 0, got %b", scenario, EX_WantRtByEX);
        if (EX_NeedRtByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRtByEX should be 0, got %b", scenario, EX_NeedRtByEX);
    endtask

    // Task to check that the "cleared" group holds previous values (for stall scenarios)
    task automatic check_cleared_group_hold;
        input string scenario;
        input logic [4:0]  exp_ALUOp;
        input logic        exp_MemRead;
        input logic        exp_MemWrite;
        input logic        exp_MemByte;
        input logic        exp_MemHalf;
        input logic        exp_MemSignExtend;
        input logic        exp_RegWrite;
        input logic        exp_Trap;
        input logic        exp_TrapCond;
        input logic        exp_EX_CanErr;
        input logic        exp_M_CanErr;
        input logic        exp_WantRsByEX;
        input logic        exp_NeedRsByEX;
        input logic        exp_WantRtByEX;
        input logic        exp_NeedRtByEX;
        if (EX_ALUOp != exp_ALUOp)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ALUOp should hold %h, got %h", scenario, exp_ALUOp, EX_ALUOp);
        if (EX_MemRead != exp_MemRead)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemRead should hold %b, got %b", scenario, exp_MemRead, EX_MemRead);
        if (EX_MemWrite != exp_MemWrite)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemWrite should hold %b, got %b", scenario, exp_MemWrite, EX_MemWrite);
        if (EX_MemByte != exp_MemByte)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemByte should hold %b, got %b", scenario, exp_MemByte, EX_MemByte);
        if (EX_MemHalf != exp_MemHalf)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemHalf should hold %b, got %b", scenario, exp_MemHalf, EX_MemHalf);
        if (EX_MemSignExtend != exp_MemSignExtend)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemSignExtend should hold %b, got %b", scenario, exp_MemSignExtend, EX_MemSignExtend);
        if (EX_RegWrite != exp_RegWrite)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_RegWrite should hold %b, got %b", scenario, exp_RegWrite, EX_RegWrite);
        if (EX_Trap != exp_Trap)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Trap should hold %b, got %b", scenario, exp_Trap, EX_Trap);
        if (EX_TrapCond != exp_TrapCond)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_TrapCond should hold %b, got %b", scenario, exp_TrapCond, EX_TrapCond);
        if (EX_EX_CanErr != exp_EX_CanErr)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_EX_CanErr should hold %b, got %b", scenario, exp_EX_CanErr, EX_EX_CanErr);
        if (EX_M_CanErr != exp_M_CanErr)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_M_CanErr should hold %b, got %b", scenario, exp_M_CanErr, EX_M_CanErr);
        if (EX_WantRsByEX != exp_WantRsByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_WantRsByEX should hold %b, got %b", scenario, exp_WantRsByEX, EX_WantRsByEX);
        if (EX_NeedRsByEX != exp_NeedRsByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRsByEX should hold %b, got %b", scenario, exp_NeedRsByEX, EX_NeedRsByEX);
        if (EX_WantRtByEX != exp_WantRtByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_WantRtByEX should hold %b, got %b", scenario, exp_WantRtByEX, EX_WantRtByEX);
        if (EX_NeedRtByEX != exp_NeedRtByEX)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRtByEX should hold %b, got %b", scenario, exp_NeedRtByEX, EX_NeedRtByEX);
    endtask

    // Task to check that the "non-cleared" group matches ID inputs
    task automatic check_non_cleared_group;
        input string scenario;
        input logic        exp_Link;
        input logic        exp_ALUSrcImm;
        input logic        exp_Movn;
        input logic        exp_Movz;
        input logic        exp_LLSC;
        input logic        exp_Left;
        input logic        exp_Right;
        input logic        exp_MemtoReg;
        input logic        exp_ReverseEndian;
        input logic [4:0]  exp_Rs;
        input logic [4:0]  exp_Rt;
        input logic        exp_KernelMode;
        input logic [31:0] exp_RestartPC;
        input logic        exp_IsBDS;
        input logic [31:0] exp_ReadData1;
        input logic [31:0] exp_ReadData2;
        input logic [31:0] exp_SignExtImm;
        input logic [4:0]  exp_Rd;
        input logic [4:0]  exp_Shamt;
        input logic [1:0]  exp_LinkRegDst;
        if (EX_Link !== exp_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Link mismatch, expected %b got %b", scenario, exp_Link, EX_Link);
        if (EX_ALUSrcImm !== exp_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ALUSrcImm mismatch, expected %b got %b", scenario, exp_ALUSrcImm, EX_ALUSrcImm);
        if (EX_Movn !== exp_Movn)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Movn mismatch, expected %b got %b", scenario, exp_Movn, EX_Movn);
        if (EX_Movz !== exp_Movz)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Movz mismatch, expected %b got %b", scenario, exp_Movz, EX_Movz);
        if (EX_LLSC !== exp_LLSC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_LLSC mismatch, expected %b got %b", scenario, exp_LLSC, EX_LLSC);
        if (EX_Left !== exp_Left)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Left mismatch, expected %b got %b", scenario, exp_Left, EX_Left);
        if (EX_Right !== exp_Right)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Right mismatch, expected %b got %b", scenario, exp_Right, EX_Right);
        if (EX_MemtoReg !== exp_MemtoReg)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemtoReg mismatch, expected %b got %b", scenario, exp_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== exp_ReverseEndian)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ReverseEndian mismatch, expected %b got %b", scenario, exp_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== exp_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Rs mismatch, expected %h got %h", scenario, exp_Rs, EX_Rs);
        if (EX_Rt !== exp_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Rt mismatch, expected %h got %h", scenario, exp_Rt, EX_Rt);
        if (EX_KernelMode !== exp_KernelMode)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_KernelMode mismatch, expected %b got %b", scenario, exp_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== exp_RestartPC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_RestartPC mismatch, expected %h got %h", scenario, exp_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== exp_IsBDS)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_IsBDS mismatch, expected %b got %b", scenario, exp_IsBDS, EX_IsBDS);
        if (EX_ReadData1 !== exp_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ReadData1 mismatch, expected %h got %h", scenario, exp_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== exp_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ReadData2 mismatch, expected %h got %h", scenario, exp_ReadData2, EX_ReadData2);
        if (EX_SignExtImm !== exp_SignExtImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_SignExtImm mismatch, expected %h got %h", scenario, exp_SignExtImm, EX_SignExtImm);
        if (EX_Rd !== exp_Rd)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Rd mismatch, expected %h got %h", scenario, exp_Rd, EX_Rd);
        if (EX_Shamt !== exp_Shamt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Shamt mismatch, expected %h got %h", scenario, exp_Shamt, EX_Shamt);
        if (EX_LinkRegDst !== exp_LinkRegDst)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_LinkRegDst mismatch, expected %b got %b", scenario, exp_LinkRegDst, EX_LinkRegDst);
    endtask

    // Function to compute expected sign-extended immediate
    function automatic [31:0] compute_signext;
        input [16:0] imm;
        compute_signext = {{15{imm[16]}}, imm};
    endfunction

    // Function to compute expected LinkRegDst
    function automatic [1:0] compute_linkregdst;
        input link;
        input regdst;
        if (link)
            compute_linkregdst = 2'b10;
        else if (regdst)
            compute_linkregdst = 2'b01;
        else
            compute_linkregdst = 2'b00;
    endfunction

    // Main test sequence
    initial begin
        // Local variables for expected values
        logic [31:0] exp_signext;
        logic [1:0]  exp_linkregdst;
        logic [4:0]  exp_rd;
        logic [4:0]  exp_shamt;

        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        ID_Flush = 1'b0;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        init_id_inputs();

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // First, establish a known baseline state by propagating
        // init_id_inputs through the pipeline without stall/flush.
        // This gives us a known "previous state" for stall tests.
        // ------------------------------------------------------------
        $display("Running: establish_baseline");
        init_id_inputs();
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now EX outputs hold the init_id_inputs values
        // Compute expected values for baseline
        exp_signext = compute_signext(ID_SignExtImm);
        exp_linkregdst = compute_linkregdst(ID_Link, ID_RegDst);
        exp_rd = ID_SignExtImm[15:11];
        exp_shamt = ID_SignExtImm[10:6];

        // ------------------------------------------------------------
        // Scenario 1: id_stall_active
        // ID_Stall asserted: cleared group should HOLD previous values,
        // non-cleared group should also HOLD previous values (stall freezes).
        // ------------------------------------------------------------
        $display("Running: id_stall_active");
        // Change ID inputs to new values
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'h0A;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend= 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian= 1'b0;
        ID_Rs           = 5'h00;
        ID_Rt           = 5'h00;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'h0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'h0;
        ID_ReadData2    = 32'h0;
        ID_SignExtImm   = 17'h0;
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Check cleared group holds previous (baseline) values
        check_cleared_group_hold("id_stall_active",
            5'h1F, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);
        // Check non-cleared group holds previous (baseline) values
        check_non_cleared_group("id_stall_active",
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            5'h1F, 5'h1E, 1'b1, 32'hDEADBEEF, 1'b1,
            32'hAAAA5555, 32'h5555AAAA, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Scenario 2: id_flush_active
        // ID_Flush asserted: cleared group should be ZERO,
        // non-cleared group should capture new ID inputs.
        // ------------------------------------------------------------
        $display("Running: id_flush_active");
        // Set new ID inputs (different from baseline)
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'h15;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend= 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian= 1'b0;
        ID_Rs           = 5'h0A;
        ID_Rt           = 5'h0B;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'hCAFEBABE;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'h11111111;
        ID_ReadData2    = 32'h22222222;
        ID_SignExtImm   = 17'h0AAAA;
        ID_Stall = 1'b0;
        ID_Flush = 1'b1;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Check cleared group is zero
        check_cleared_group_zero("id_flush_active");
        // Check non-cleared group captures new ID inputs
        exp_signext = compute_signext(ID_SignExtImm);
        exp_linkregdst = compute_linkregdst(ID_Link, ID_RegDst);
        exp_rd = ID_SignExtImm[15:11];
        exp_shamt = ID_SignExtImm[10:6];
        check_non_cleared_group("id_flush_active",
            ID_Link, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC,
            ID_Left, ID_Right, ID_MemtoReg, ID_ReverseEndian,
            ID_Rs, ID_Rt, ID_KernelMode, ID_RestartPC, ID_IsBDS,
            ID_ReadData1, ID_ReadData2, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // Scenario 3: id_stall_with_aluop
        // ID_Stall with specific ALUOp: cleared group should HOLD previous.
        // First establish a new baseline, then stall.
        // ------------------------------------------------------------
        $display("Running: id_stall_with_aluop");
        // Establish new baseline with specific ALUOp
        init_id_inputs();
        ID_ALUOp = 5'b10101;
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now stall with different inputs
        ID_ALUOp = 5'b01010;
        ID_MemRead = 1'b0;
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Check cleared group holds previous baseline (5'b10101, all 1's)
        check_cleared_group_hold("id_stall_with_aluop",
            5'b10101, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);
        // Check non-cleared group holds previous baseline
        exp_signext = compute_signext(17'h1ABCD);
        exp_linkregdst = compute_linkregdst(1'b1, 1'b1);
        exp_rd = 17'h1ABCD[15:11];
        exp_shamt = 17'h1ABCD[10:6];
        check_non_cleared_group("id_stall_with_aluop",
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            5'h1F, 5'h1E, 1'b1, 32'hDEADBEEF, 1'b1,
            32'hAAAA5555, 32'h5555AAAA, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Scenario 4: id_flush_with_memread
        // ID_Flush with MemRead=1: cleared group should be ZERO.
        // ------------------------------------------------------------
        $display("Running: id_flush_with_memread");
        init_id_inputs();
        ID_MemRead = 1'b1;
        ID_Flush = 1'b1;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("id_flush_with_memread");
        exp_signext = compute_signext(ID_SignExtImm);
        exp_linkregdst = compute_linkregdst(ID_Link, ID_RegDst);
        exp_rd = ID_SignExtImm[15:11];
        exp_shamt = ID_SignExtImm[10:6];
        check_non_cleared_group("id_flush_with_memread",
            ID_Link, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC,
            ID_Left, ID_Right, ID_MemtoReg, ID_ReverseEndian,
            ID_Rs, ID_Rt, ID_KernelMode, ID_RestartPC, ID_IsBDS,
            ID_ReadData1, ID_ReadData2, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // Scenario 5: stall_with_register_write
        // ID_Stall with RegWrite=1: cleared group should HOLD previous.
        // First establish baseline, then stall.
        // ------------------------------------------------------------
        $display("Running: stall_with_register_write");
        // Establish baseline with RegWrite=1
        init_id_inputs();
        ID_RegWrite = 1'b1;
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now stall with RegWrite=0
        ID_RegWrite = 1'b0;
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Check cleared group holds previous (RegWrite=1)
        check_cleared_group_hold("stall_with_register_write",
            5'h1F, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);
        exp_signext = compute_signext(17'h1ABCD);
        exp_linkregdst = compute_linkregdst(1'b1, 1'b1);
        exp_rd = 17'h1ABCD[15:11];
        exp_shamt = 17'h1ABCD[10:6];
        check_non_cleared_group("stall_with_register_write",
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            5'h1F, 5'h1E, 1'b1, 32'hDEADBEEF, 1'b1,
            32'hAAAA5555, 32'h5555AAAA, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Scenario 6: flush_with_memory_write
        // ID_Flush with MemWrite=1: cleared group should be ZERO.
        // ------------------------------------------------------------
        $display("Running: flush_with_memory_write");
        init_id_inputs();
        ID_MemWrite = 1'b1;
        ID_Flush = 1'b1;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("flush_with_memory_write");
        exp_signext = compute_signext(ID_SignExtImm);
        exp_linkregdst = compute_linkregdst(ID_Link, ID_RegDst);
        exp_rd = ID_SignExtImm[15:11];
        exp_shamt = ID_SignExtImm[10:6];
        check_non_cleared_group("flush_with_memory_write",
            ID_Link, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC,
            ID_Left, ID_Right, ID_MemtoReg, ID_ReverseEndian,
            ID_Rs, ID_Rt, ID_KernelMode, ID_RestartPC, ID_IsBDS,
            ID_ReadData1, ID_ReadData2, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // Additional corner: EX_Stall prevents update
        // When EX_Stall is asserted, pipeline registers should hold
        // their current values regardless of ID_Stall or ID_Flush.
        // ------------------------------------------------------------
        $display("Running: ex_stall_prevents_update");
        // First establish a known baseline
        init_id_inputs();
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now assert EX_Stall with ID_Stall and new inputs
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'h0A;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend= 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian= 1'b0;
        ID_Rs           = 5'h00;
        ID_Rt           = 5'h00;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'h0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'h0;
        ID_ReadData2    = 32'h0;
        ID_SignExtImm   = 17'h0;
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        @(posedge clock);
        // Outputs should hold previous baseline values (all 1's from init)
        check_cleared_group_hold("ex_stall_prevents_update",
            5'h1F, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);
        exp_signext = compute_signext(17'h1ABCD);
        exp_linkregdst = compute_linkregdst(1'b1, 1'b1);
        exp_rd = 17'h1ABCD[15:11];
        exp_shamt = 17'h1ABCD[10:6];
        check_non_cleared_group("ex_stall_prevents_update",
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            5'h1F, 5'h1E, 1'b1, 32'hDEADBEEF, 1'b1,
            32'hAAAA5555, 32'h5555AAAA, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        EX_Stall = 1'b0;
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Additional corner: ID_Flush with EX_Stall
        // EX_Stall should prevent flush from taking effect.
        // ------------------------------------------------------------
        $display("Running: ex_stall_prevents_flush");
        // Establish baseline
        init_id_inputs();
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now assert ID_Flush and EX_Stall together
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
        ID_MemSignExtend= 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian= 1'b0;
        ID_Rs           = 5'h00;
        ID_Rt           = 5'h00;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'h0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'h0;
        ID_ReadData2    = 32'h0;
        ID_SignExtImm   = 17'h0;
        ID_Flush = 1'b1;
        EX_Stall = 1'b1;
        @(posedge clock);
        // Outputs should hold previous baseline values (flush prevented by EX_Stall)
        check_cleared_group_hold("ex_stall_prevents_flush",
            5'h1F, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);
        exp_signext = compute_signext(17'h1ABCD);
        exp_linkregdst = compute_linkregdst(1'b1, 1'b1);
        exp_rd = 17'h1ABCD[15:11];
        exp_shamt = 17'h1ABCD[10:6];
        check_non_cleared_group("ex_stall_prevents_flush",
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            5'h1F, 5'h1E, 1'b1, 32'hDEADBEEF, 1'b1,
            32'hAAAA5555, 32'h5555AAAA, exp_signext, exp_rd, exp_shamt, exp_linkregdst);
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;

        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end

endmodule

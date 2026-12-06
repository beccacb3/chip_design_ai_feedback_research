// Testbench for IDEX_Stage: REQ_NORMAL_PASS_THROUGH
// Verifies that when no reset, stall, or flush is asserted, all pipeline
// registers capture the ID stage inputs on the rising clock edge and forward
// them to the EX stage outputs.

`timescale 1ns / 1ps

module tb_REQ_NORMAL_PASS_THROUGH;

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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Functions to compute expected combinational outputs
    function automatic [1:0] compute_EX_LinkRegDst(logic EX_Link_val, logic EX_RegDst_val);
        if (EX_Link_val)
            return 2'b10;
        else if (EX_RegDst_val)
            return 2'b01;
        else
            return 2'b00;
    endfunction

    function automatic [31:0] compute_EX_SignExtImm(logic [16:0] imm);
        return {{15{imm[16]}}, imm};
    endfunction

    function automatic [4:0] compute_EX_Rd(logic [31:0] sign_ext_imm);
        return sign_ext_imm[15:11];
    endfunction

    function automatic [4:0] compute_EX_Shamt(logic [31:0] sign_ext_imm);
        return sign_ext_imm[10:6];
    endfunction

    // Task to apply reset
    task apply_reset;
        reset <= 1'b1;
        ID_Flush <= 1'b0;
        ID_Stall <= 1'b0;
        EX_Stall <= 1'b0;
        ID_Link <= 1'b0;
        ID_RegDst <= 1'b0;
        ID_ALUSrcImm <= 1'b0;
        ID_ALUOp <= 5'b0;
        ID_Movn <= 1'b0;
        ID_Movz <= 1'b0;
        ID_LLSC <= 1'b0;
        ID_MemRead <= 1'b0;
        ID_MemWrite <= 1'b0;
        ID_MemByte <= 1'b0;
        ID_MemHalf <= 1'b0;
        ID_MemSignExtend <= 1'b0;
        ID_Left <= 1'b0;
        ID_Right <= 1'b0;
        ID_RegWrite <= 1'b0;
        ID_MemtoReg <= 1'b0;
        ID_ReverseEndian <= 1'b0;
        ID_Rs <= 5'b0;
        ID_Rt <= 5'b0;
        ID_WantRsByEX <= 1'b0;
        ID_NeedRsByEX <= 1'b0;
        ID_WantRtByEX <= 1'b0;
        ID_NeedRtByEX <= 1'b0;
        ID_KernelMode <= 1'b0;
        ID_RestartPC <= 32'b0;
        ID_IsBDS <= 1'b0;
        ID_Trap <= 1'b0;
        ID_TrapCond <= 1'b0;
        ID_EX_CanErr <= 1'b0;
        ID_M_CanErr <= 1'b0;
        ID_ReadData1 <= 32'b0;
        ID_ReadData2 <= 32'b0;
        ID_SignExtImm <= 17'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to drive ID inputs and check EX outputs after one clock cycle
    // Drives inputs at negedge to avoid races with DUT sampling at posedge
    task drive_and_check(
        input string test_name,
        input logic        in_ID_Link,
        input logic        in_ID_RegDst,
        input logic        in_ID_ALUSrcImm,
        input logic [4:0]  in_ID_ALUOp,
        input logic        in_ID_Movn,
        input logic        in_ID_Movz,
        input logic        in_ID_LLSC,
        input logic        in_ID_MemRead,
        input logic        in_ID_MemWrite,
        input logic        in_ID_MemByte,
        input logic        in_ID_MemHalf,
        input logic        in_ID_MemSignExtend,
        input logic        in_ID_Left,
        input logic        in_ID_Right,
        input logic        in_ID_RegWrite,
        input logic        in_ID_MemtoReg,
        input logic        in_ID_ReverseEndian,
        input logic [4:0]  in_ID_Rs,
        input logic [4:0]  in_ID_Rt,
        input logic        in_ID_WantRsByEX,
        input logic        in_ID_NeedRsByEX,
        input logic        in_ID_WantRtByEX,
        input logic        in_ID_NeedRtByEX,
        input logic        in_ID_KernelMode,
        input logic [31:0] in_ID_RestartPC,
        input logic        in_ID_IsBDS,
        input logic        in_ID_Trap,
        input logic        in_ID_TrapCond,
        input logic        in_ID_EX_CanErr,
        input logic        in_ID_M_CanErr,
        input logic [31:0] in_ID_ReadData1,
        input logic [31:0] in_ID_ReadData2,
        input logic [16:0] in_ID_SignExtImm
    );
        logic [1:0]  expected_LinkRegDst;
        logic [31:0] expected_SignExtImm;
        logic [4:0]  expected_Rd;
        logic [4:0]  expected_Shamt;

        // Drive inputs at negedge to ensure stable values before posedge sampling
        @(negedge clock);
        ID_Link          <= in_ID_Link;
        ID_RegDst        <= in_ID_RegDst;
        ID_ALUSrcImm     <= in_ID_ALUSrcImm;
        ID_ALUOp         <= in_ID_ALUOp;
        ID_Movn          <= in_ID_Movn;
        ID_Movz          <= in_ID_Movz;
        ID_LLSC          <= in_ID_LLSC;
        ID_MemRead       <= in_ID_MemRead;
        ID_MemWrite      <= in_ID_MemWrite;
        ID_MemByte       <= in_ID_MemByte;
        ID_MemHalf       <= in_ID_MemHalf;
        ID_MemSignExtend <= in_ID_MemSignExtend;
        ID_Left          <= in_ID_Left;
        ID_Right         <= in_ID_Right;
        ID_RegWrite      <= in_ID_RegWrite;
        ID_MemtoReg      <= in_ID_MemtoReg;
        ID_ReverseEndian <= in_ID_ReverseEndian;
        ID_Rs            <= in_ID_Rs;
        ID_Rt            <= in_ID_Rt;
        ID_WantRsByEX    <= in_ID_WantRsByEX;
        ID_NeedRsByEX    <= in_ID_NeedRsByEX;
        ID_WantRtByEX    <= in_ID_WantRtByEX;
        ID_NeedRtByEX    <= in_ID_NeedRtByEX;
        ID_KernelMode    <= in_ID_KernelMode;
        ID_RestartPC     <= in_ID_RestartPC;
        ID_IsBDS         <= in_ID_IsBDS;
        ID_Trap          <= in_ID_Trap;
        ID_TrapCond      <= in_ID_TrapCond;
        ID_EX_CanErr     <= in_ID_EX_CanErr;
        ID_M_CanErr      <= in_ID_M_CanErr;
        ID_ReadData1     <= in_ID_ReadData1;
        ID_ReadData2     <= in_ID_ReadData2;
        ID_SignExtImm    <= in_ID_SignExtImm;

        // Wait for posedge clock where DUT samples
        @(posedge clock);

        // After posedge, outputs should reflect the driven inputs
        if (EX_Link !== in_ID_Link)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Link mismatch. Expected %b, got %b", test_name, in_ID_Link, EX_Link);
        if (EX_ALUSrcImm !== in_ID_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ALUSrcImm mismatch. Expected %b, got %b", test_name, in_ID_ALUSrcImm, EX_ALUSrcImm);
        if (EX_ALUOp !== in_ID_ALUOp)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ALUOp mismatch. Expected %b, got %b", test_name, in_ID_ALUOp, EX_ALUOp);
        if (EX_Movn !== in_ID_Movn)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Movn mismatch. Expected %b, got %b", test_name, in_ID_Movn, EX_Movn);
        if (EX_Movz !== in_ID_Movz)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Movz mismatch. Expected %b, got %b", test_name, in_ID_Movz, EX_Movz);
        if (EX_LLSC !== in_ID_LLSC)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_LLSC mismatch. Expected %b, got %b", test_name, in_ID_LLSC, EX_LLSC);
        if (EX_MemRead !== in_ID_MemRead)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemRead mismatch. Expected %b, got %b", test_name, in_ID_MemRead, EX_MemRead);
        if (EX_MemWrite !== in_ID_MemWrite)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemWrite mismatch. Expected %b, got %b", test_name, in_ID_MemWrite, EX_MemWrite);
        if (EX_MemByte !== in_ID_MemByte)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemByte mismatch. Expected %b, got %b", test_name, in_ID_MemByte, EX_MemByte);
        if (EX_MemHalf !== in_ID_MemHalf)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemHalf mismatch. Expected %b, got %b", test_name, in_ID_MemHalf, EX_MemHalf);
        if (EX_MemSignExtend !== in_ID_MemSignExtend)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemSignExtend mismatch. Expected %b, got %b", test_name, in_ID_MemSignExtend, EX_MemSignExtend);
        if (EX_Left !== in_ID_Left)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Left mismatch. Expected %b, got %b", test_name, in_ID_Left, EX_Left);
        if (EX_Right !== in_ID_Right)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Right mismatch. Expected %b, got %b", test_name, in_ID_Right, EX_Right);
        if (EX_RegWrite !== in_ID_RegWrite)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_RegWrite mismatch. Expected %b, got %b", test_name, in_ID_RegWrite, EX_RegWrite);
        if (EX_MemtoReg !== in_ID_MemtoReg)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemtoReg mismatch. Expected %b, got %b", test_name, in_ID_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== in_ID_ReverseEndian)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReverseEndian mismatch. Expected %b, got %b", test_name, in_ID_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== in_ID_Rs)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rs mismatch. Expected %b, got %b", test_name, in_ID_Rs, EX_Rs);
        if (EX_Rt !== in_ID_Rt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rt mismatch. Expected %b, got %b", test_name, in_ID_Rt, EX_Rt);
        if (EX_WantRsByEX !== in_ID_WantRsByEX)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_WantRsByEX mismatch. Expected %b, got %b", test_name, in_ID_WantRsByEX, EX_WantRsByEX);
        if (EX_NeedRsByEX !== in_ID_NeedRsByEX)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRsByEX mismatch. Expected %b, got %b", test_name, in_ID_NeedRsByEX, EX_NeedRsByEX);
        if (EX_WantRtByEX !== in_ID_WantRtByEX)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_WantRtByEX mismatch. Expected %b, got %b", test_name, in_ID_WantRtByEX, EX_WantRtByEX);
        if (EX_NeedRtByEX !== in_ID_NeedRtByEX)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRtByEX mismatch. Expected %b, got %b", test_name, in_ID_NeedRtByEX, EX_NeedRtByEX);
        if (EX_KernelMode !== in_ID_KernelMode)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_KernelMode mismatch. Expected %b, got %b", test_name, in_ID_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== in_ID_RestartPC)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_RestartPC mismatch. Expected %h, got %h", test_name, in_ID_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== in_ID_IsBDS)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_IsBDS mismatch. Expected %b, got %b", test_name, in_ID_IsBDS, EX_IsBDS);
        if (EX_Trap !== in_ID_Trap)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Trap mismatch. Expected %b, got %b", test_name, in_ID_Trap, EX_Trap);
        if (EX_TrapCond !== in_ID_TrapCond)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_TrapCond mismatch. Expected %b, got %b", test_name, in_ID_TrapCond, EX_TrapCond);
        if (EX_EX_CanErr !== in_ID_EX_CanErr)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_EX_CanErr mismatch. Expected %b, got %b", test_name, in_ID_EX_CanErr, EX_EX_CanErr);
        if (EX_M_CanErr !== in_ID_M_CanErr)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_M_CanErr mismatch. Expected %b, got %b", test_name, in_ID_M_CanErr, EX_M_CanErr);
        if (EX_ReadData1 !== in_ID_ReadData1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData1 mismatch. Expected %h, got %h", test_name, in_ID_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== in_ID_ReadData2)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData2 mismatch. Expected %h, got %h", test_name, in_ID_ReadData2, EX_ReadData2);

        // Check combinational outputs derived from registered values
        expected_LinkRegDst = compute_EX_LinkRegDst(in_ID_Link, in_ID_RegDst);
        if (EX_LinkRegDst !== expected_LinkRegDst)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_LinkRegDst mismatch. Expected %b, got %b", test_name, expected_LinkRegDst, EX_LinkRegDst);

        expected_SignExtImm = compute_EX_SignExtImm(in_ID_SignExtImm);
        if (EX_SignExtImm !== expected_SignExtImm)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_SignExtImm mismatch. Expected %h, got %h", test_name, expected_SignExtImm, EX_SignExtImm);

        expected_Rd = compute_EX_Rd(expected_SignExtImm);
        expected_Shamt = compute_EX_Shamt(expected_SignExtImm);
        if (EX_Rd !== expected_Rd)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rd mismatch. Expected %b, got %b", test_name, expected_Rd, EX_Rd);
        if (EX_Shamt !== expected_Shamt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Shamt mismatch. Expected %b, got %b", test_name, expected_Shamt, EX_Shamt);
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        clock = 1'b0;

        // Apply reset first
        apply_reset();

        // Ensure stall/flush are deasserted for normal operation
        ID_Stall <= 1'b0;
        EX_Stall <= 1'b0;
        ID_Flush <= 1'b0;

        // ------------------------------------------------------------
        // Scenario: normal_operation
        // Simple pass-through with minimal toggling
        // ------------------------------------------------------------
        drive_and_check(
            "normal_operation",
            1'b0,            // ID_Link
            1'b0,            // ID_RegDst
            1'b0,            // ID_ALUSrcImm
            5'b0,            // ID_ALUOp
            1'b0,            // ID_Movn
            1'b0,            // ID_Movz
            1'b0,            // ID_LLSC
            1'b0,            // ID_MemRead
            1'b0,            // ID_MemWrite
            1'b0,            // ID_MemByte
            1'b0,            // ID_MemHalf
            1'b0,            // ID_MemSignExtend
            1'b0,            // ID_Left
            1'b0,            // ID_Right
            1'b0,            // ID_RegWrite
            1'b0,            // ID_MemtoReg
            1'b0,            // ID_ReverseEndian
            5'b0,            // ID_Rs
            5'b0,            // ID_Rt
            1'b0,            // ID_WantRsByEX
            1'b0,            // ID_NeedRsByEX
            1'b0,            // ID_WantRtByEX
            1'b0,            // ID_NeedRtByEX
            1'b0,            // ID_KernelMode
            32'h0000_0000,   // ID_RestartPC
            1'b0,            // ID_IsBDS
            1'b0,            // ID_Trap
            1'b0,            // ID_TrapCond
            1'b0,            // ID_EX_CanErr
            1'b0,            // ID_M_CanErr
            32'h0000_0000,   // ID_ReadData1
            32'h0000_0000,   // ID_ReadData2
            17'b0            // ID_SignExtImm
        );

        // ------------------------------------------------------------
        // Scenario: normal_with_data
        // Drive non-zero data values
        // ------------------------------------------------------------
        drive_and_check(
            "normal_with_data",
            1'b0,            // ID_Link
            1'b1,            // ID_RegDst
            1'b1,            // ID_ALUSrcImm
            5'b11111,        // ID_ALUOp
            1'b0,            // ID_Movn
            1'b0,            // ID_Movz
            1'b0,            // ID_LLSC
            1'b0,            // ID_MemRead
            1'b0,            // ID_MemWrite
            1'b0,            // ID_MemByte
            1'b0,            // ID_MemHalf
            1'b0,            // ID_MemSignExtend
            1'b0,            // ID_Left
            1'b0,            // ID_Right
            1'b1,            // ID_RegWrite
            1'b0,            // ID_MemtoReg
            1'b0,            // ID_ReverseEndian
            5'b10101,        // ID_Rs
            5'b01010,        // ID_Rt
            1'b1,            // ID_WantRsByEX
            1'b0,            // ID_NeedRsByEX
            1'b0,            // ID_WantRtByEX
            1'b1,            // ID_NeedRtByEX
            1'b1,            // ID_KernelMode
            32'hDEAD_BEEF,   // ID_RestartPC
            1'b1,            // ID_IsBDS
            1'b0,            // ID_Trap
            1'b0,            // ID_TrapCond
            1'b0,            // ID_EX_CanErr
            1'b0,            // ID_M_CanErr
            32'hAAAA_BBBB,   // ID_ReadData1
            32'hCCCC_DDDD,   // ID_ReadData2
            17'h1_5555       // ID_SignExtImm (positive)
        );

        // ------------------------------------------------------------
        // Scenario: normal_with_control
        // Toggle all control signals to non-default values
        // ------------------------------------------------------------
        drive_and_check(
            "normal_with_control",
            1'b1,            // ID_Link
            1'b0,            // ID_RegDst
            1'b0,            // ID_ALUSrcImm
            5'b01010,        // ID_ALUOp
            1'b1,            // ID_Movn
            1'b0,            // ID_Movz
            1'b1,            // ID_LLSC
            1'b1,            // ID_MemRead
            1'b0,            // ID_MemWrite
            1'b1,            // ID_MemByte
            1'b0,            // ID_MemHalf
            1'b1,            // ID_MemSignExtend
            1'b1,            // ID_Left
            1'b0,            // ID_Right
            1'b0,            // ID_RegWrite
            1'b1,            // ID_MemtoReg
            1'b1,            // ID_ReverseEndian
            5'b11111,        // ID_Rs
            5'b00000,        // ID_Rt
            1'b0,            // ID_WantRsByEX
            1'b1,            // ID_NeedRsByEX
            1'b1,            // ID_WantRtByEX
            1'b0,            // ID_NeedRtByEX
            1'b0,            // ID_KernelMode
            32'h1234_5678,   // ID_RestartPC
            1'b0,            // ID_IsBDS
            1'b1,            // ID_Trap
            1'b1,            // ID_TrapCond
            1'b1,            // ID_EX_CanErr
            1'b1,            // ID_M_CanErr
            32'h1111_2222,   // ID_ReadData1
            32'h3333_4444,   // ID_ReadData2
            17'h0_AAAA       // ID_SignExtImm (positive)
        );

        // ------------------------------------------------------------
        // Corner: negative sign-extend
        // ------------------------------------------------------------
        drive_and_check(
            "normal_sign_ext_neg",
            1'b0,            // ID_Link
            1'b1,            // ID_RegDst
            1'b0,            // ID_ALUSrcImm
            5'b0,            // ID_ALUOp
            1'b0,            // ID_Movn
            1'b0,            // ID_Movz
            1'b0,            // ID_LLSC
            1'b0,            // ID_MemRead
            1'b0,            // ID_MemWrite
            1'b0,            // ID_MemByte
            1'b0,            // ID_MemHalf
            1'b0,            // ID_MemSignExtend
            1'b0,            // ID_Left
            1'b0,            // ID_Right
            1'b0,            // ID_RegWrite
            1'b0,            // ID_MemtoReg
            1'b0,            // ID_ReverseEndian
            5'b0,            // ID_Rs
            5'b0,            // ID_Rt
            1'b0,            // ID_WantRsByEX
            1'b0,            // ID_NeedRsByEX
            1'b0,            // ID_WantRtByEX
            1'b0,            // ID_NeedRtByEX
            1'b0,            // ID_KernelMode
            32'h0,           // ID_RestartPC
            1'b0,            // ID_IsBDS
            1'b0,            // ID_Trap
            1'b0,            // ID_TrapCond
            1'b0,            // ID_EX_CanErr
            1'b0,            // ID_M_CanErr
            32'h0,           // ID_ReadData1
            32'h0,           // ID_ReadData2
            17'h1_0000       // ID_SignExtImm (negative)
        );

        // ------------------------------------------------------------
        // Corner: Link=1, RegDst=1 => LinkRegDst=2'b10
        // ------------------------------------------------------------
        drive_and_check(
            "normal_link_regdst",
            1'b1,            // ID_Link
            1'b1,            // ID_RegDst
            1'b0,            // ID_ALUSrcImm
            5'b0,            // ID_ALUOp
            1'b0,            // ID_Movn
            1'b0,            // ID_Movz
            1'b0,            // ID_LLSC
            1'b0,            // ID_MemRead
            1'b0,            // ID_MemWrite
            1'b0,            // ID_MemByte
            1'b0,            // ID_MemHalf
            1'b0,            // ID_MemSignExtend
            1'b0,            // ID_Left
            1'b0,            // ID_Right
            1'b0,            // ID_RegWrite
            1'b0,            // ID_MemtoReg
            1'b0,            // ID_ReverseEndian
            5'b0,            // ID_Rs
            5'b0,            // ID_Rt
            1'b0,            // ID_WantRsByEX
            1'b0,            // ID_NeedRsByEX
            1'b0,            // ID_WantRtByEX
            1'b0,            // ID_NeedRtByEX
            1'b0,            // ID_KernelMode
            32'h0,           // ID_RestartPC
            1'b0,            // ID_IsBDS
            1'b0,            // ID_Trap
            1'b0,            // ID_TrapCond
            1'b0,            // ID_EX_CanErr
            1'b0,            // ID_M_CanErr
            32'h0,           // ID_ReadData1
            32'h0,           // ID_ReadData2
            17'b0            // ID_SignExtImm
        );

        // ------------------------------------------------------------
        // Corner: Link=0, RegDst=0 => LinkRegDst=2'b00
        // ------------------------------------------------------------
        drive_and_check(
            "normal_no_link_no_regdst",
            1'b0,            // ID_Link
            1'b0,            // ID_RegDst
            1'b0,            // ID_ALUSrcImm
            5'b0,            // ID_ALUOp
            1'b0,            // ID_Movn
            1'b0,            // ID_Movz
            1'b0,            // ID_LLSC
            1'b0,            // ID_MemRead
            1'b0,            // ID_MemWrite
            1'b0,            // ID_MemByte
            1'b0,            // ID_MemHalf
            1'b0,            // ID_MemSignExtend
            1'b0,            // ID_Left
            1'b0,            // ID_Right
            1'b0,            // ID_RegWrite
            1'b0,            // ID_MemtoReg
            1'b0,            // ID_ReverseEndian
            5'b0,            // ID_Rs
            5'b0,            // ID_Rt
            1'b0,            // ID_WantRsByEX
            1'b0,            // ID_NeedRsByEX
            1'b0,            // ID_WantRtByEX
            1'b0,            // ID_NeedRtByEX
            1'b0,            // ID_KernelMode
            32'h0,           // ID_RestartPC
            1'b0,            // ID_IsBDS
            1'b0,            // ID_Trap
            1'b0,            // ID_TrapCond
            1'b0,            // ID_EX_CanErr
            1'b0,            // ID_M_CanErr
            32'h0,           // ID_ReadData1
            32'h0,           // ID_ReadData2
            17'b0            // ID_SignExtImm
        );

        // All tests passed
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        $finish;
    end

endmodule

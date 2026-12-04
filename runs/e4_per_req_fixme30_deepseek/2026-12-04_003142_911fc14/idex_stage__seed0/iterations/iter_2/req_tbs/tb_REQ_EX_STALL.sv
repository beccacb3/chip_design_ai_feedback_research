`timescale 1ns/1ps

module tb_REQ_EX_STALL;
    // Clock and reset
    logic clock = 0;
    logic reset = 1;
    
    // Control signals
    logic ID_Flush, ID_Stall, EX_Stall;
    
    // ID stage inputs
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC;
    logic ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf;
    logic ID_MemSignExtend, ID_Left, ID_Right;
    logic ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    logic [4:0] ID_Rs, ID_Rt;
    logic ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    logic ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic ID_IsBDS, ID_Trap, ID_TrapCond;
    logic ID_EX_CanErr, ID_M_CanErr;
    logic [31:0] ID_ReadData1, ID_ReadData2;
    logic [16:0] ID_SignExtImm;
    
    // EX stage outputs
    logic EX_Link;
    logic [1:0] EX_LinkRegDst;
    logic EX_ALUSrcImm;
    logic [4:0] EX_ALUOp;
    logic EX_Movn, EX_Movz, EX_LLSC;
    logic EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
    logic EX_MemSignExtend, EX_Left, EX_Right;
    logic EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    logic [4:0] EX_Rs, EX_Rt;
    logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS, EX_Trap, EX_TrapCond;
    logic EX_EX_CanErr, EX_M_CanErr;
    logic [31:0] EX_ReadData1, EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd, EX_Shamt;
    
    // DUT instantiation
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );
    
    // Clock generation
    always #5 clock = ~clock;
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        // Initialize all inputs to known values
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b0;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 5'b0;
        ID_Rt = 5'b0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'b0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'b0;
        ID_ReadData2 = 32'b0;
        ID_SignExtImm = 17'b0;
        @(negedge clock);
        reset = 0;
        @(negedge clock);
    endtask
    
    // Task to load a known instruction into the pipeline
    task load_instruction();
        // Set unique values for all inputs
        ID_Link = 1;
        ID_RegDst = 1;
        ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b10101;
        ID_Movn = 1;
        ID_Movz = 1;
        ID_LLSC = 1;
        ID_MemRead = 1;
        ID_MemWrite = 1;
        ID_MemByte = 1;
        ID_MemHalf = 1;
        ID_MemSignExtend = 1;
        ID_Left = 1;
        ID_Right = 1;
        ID_RegWrite = 1;
        ID_MemtoReg = 1;
        ID_ReverseEndian = 1;
        ID_Rs = 5'b01010;
        ID_Rt = 5'b10100;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        ID_KernelMode = 1;
        ID_RestartPC = 32'hDEADBEEF;
        ID_IsBDS = 1;
        ID_Trap = 1;
        ID_TrapCond = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_ReadData1 = 32'h12345678;
        ID_ReadData2 = 32'h9ABCDEF0;
        ID_SignExtImm = 17'h1ABCD;
        @(negedge clock);
    endtask
    
    // Task to check all outputs match expected values
    task check_outputs(
        input logic exp_Link,
        input logic [1:0] exp_LinkRegDst,
        input logic exp_ALUSrcImm,
        input logic [4:0] exp_ALUOp,
        input logic exp_Movn,
        input logic exp_Movz,
        input logic exp_LLSC,
        input logic exp_MemRead,
        input logic exp_MemWrite,
        input logic exp_MemByte,
        input logic exp_MemHalf,
        input logic exp_MemSignExtend,
        input logic exp_Left,
        input logic exp_Right,
        input logic exp_RegWrite,
        input logic exp_MemtoReg,
        input logic exp_ReverseEndian,
        input logic [4:0] exp_Rs,
        input logic [4:0] exp_Rt,
        input logic exp_WantRsByEX,
        input logic exp_NeedRsByEX,
        input logic exp_WantRtByEX,
        input logic exp_NeedRtByEX,
        input logic exp_KernelMode,
        input logic [31:0] exp_RestartPC,
        input logic exp_IsBDS,
        input logic exp_Trap,
        input logic exp_TrapCond,
        input logic exp_EX_CanErr,
        input logic exp_M_CanErr,
        input logic [31:0] exp_ReadData1,
        input logic [31:0] exp_ReadData2,
        input logic [31:0] exp_SignExtImm,
        input logic [4:0] exp_Rd,
        input logic [4:0] exp_Shamt,
        input string check_name
    );
        // Check each output
        if (EX_Link !== exp_Link) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Link mismatch: expected %0b got %0b", check_name, exp_Link, EX_Link);
        if (EX_LinkRegDst !== exp_LinkRegDst) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_LinkRegDst mismatch: expected %0b got %0b", check_name, exp_LinkRegDst, EX_LinkRegDst);
        if (EX_ALUSrcImm !== exp_ALUSrcImm) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_ALUSrcImm mismatch: expected %0b got %0b", check_name, exp_ALUSrcImm, EX_ALUSrcImm);
        if (EX_ALUOp !== exp_ALUOp) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_ALUOp mismatch: expected %0h got %0h", check_name, exp_ALUOp, EX_ALUOp);
        if (EX_Movn !== exp_Movn) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Movn mismatch: expected %0b got %0b", check_name, exp_Movn, EX_Movn);
        if (EX_Movz !== exp_Movz) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Movz mismatch: expected %0b got %0b", check_name, exp_Movz, EX_Movz);
        if (EX_LLSC !== exp_LLSC) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_LLSC mismatch: expected %0b got %0b", check_name, exp_LLSC, EX_LLSC);
        if (EX_MemRead !== exp_MemRead) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_MemRead mismatch: expected %0b got %0b", check_name, exp_MemRead, EX_MemRead);
        if (EX_MemWrite !== exp_MemWrite) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_MemWrite mismatch: expected %0b got %0b", check_name, exp_MemWrite, EX_MemWrite);
        if (EX_MemByte !== exp_MemByte) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_MemByte mismatch: expected %0b got %0b", check_name, exp_MemByte, EX_MemByte);
        if (EX_MemHalf !== exp_MemHalf) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_MemHalf mismatch: expected %0b got %0b", check_name, exp_MemHalf, EX_MemHalf);
        if (EX_MemSignExtend !== exp_MemSignExtend) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_MemSignExtend mismatch: expected %0b got %0b", check_name, exp_MemSignExtend, EX_MemSignExtend);
        if (EX_Left !== exp_Left) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Left mismatch: expected %0b got %0b", check_name, exp_Left, EX_Left);
        if (EX_Right !== exp_Right) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Right mismatch: expected %0b got %0b", check_name, exp_Right, EX_Right);
        if (EX_RegWrite !== exp_RegWrite) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_RegWrite mismatch: expected %0b got %0b", check_name, exp_RegWrite, EX_RegWrite);
        if (EX_MemtoReg !== exp_MemtoReg) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_MemtoReg mismatch: expected %0b got %0b", check_name, exp_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== exp_ReverseEndian) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_ReverseEndian mismatch: expected %0b got %0b", check_name, exp_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== exp_Rs) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Rs mismatch: expected %0h got %0h", check_name, exp_Rs, EX_Rs);
        if (EX_Rt !== exp_Rt) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Rt mismatch: expected %0h got %0h", check_name, exp_Rt, EX_Rt);
        if (EX_WantRsByEX !== exp_WantRsByEX) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_WantRsByEX mismatch: expected %0b got %0b", check_name, exp_WantRsByEX, EX_WantRsByEX);
        if (EX_NeedRsByEX !== exp_NeedRsByEX) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_NeedRsByEX mismatch: expected %0b got %0b", check_name, exp_NeedRsByEX, EX_NeedRsByEX);
        if (EX_WantRtByEX !== exp_WantRtByEX) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_WantRtByEX mismatch: expected %0b got %0b", check_name, exp_WantRtByEX, EX_WantRtByEX);
        if (EX_NeedRtByEX !== exp_NeedRtByEX) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_NeedRtByEX mismatch: expected %0b got %0b", check_name, exp_NeedRtByEX, EX_NeedRtByEX);
        if (EX_KernelMode !== exp_KernelMode) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_KernelMode mismatch: expected %0b got %0b", check_name, exp_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== exp_RestartPC) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_RestartPC mismatch: expected %0h got %0h", check_name, exp_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== exp_IsBDS) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_IsBDS mismatch: expected %0b got %0b", check_name, exp_IsBDS, EX_IsBDS);
        if (EX_Trap !== exp_Trap) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Trap mismatch: expected %0b got %0b", check_name, exp_Trap, EX_Trap);
        if (EX_TrapCond !== exp_TrapCond) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_TrapCond mismatch: expected %0b got %0b", check_name, exp_TrapCond, EX_TrapCond);
        if (EX_EX_CanErr !== exp_EX_CanErr) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_EX_CanErr mismatch: expected %0b got %0b", check_name, exp_EX_CanErr, EX_EX_CanErr);
        if (EX_M_CanErr !== exp_M_CanErr) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_M_CanErr mismatch: expected %0b got %0b", check_name, exp_M_CanErr, EX_M_CanErr);
        if (EX_ReadData1 !== exp_ReadData1) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_ReadData1 mismatch: expected %0h got %0h", check_name, exp_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== exp_ReadData2) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_ReadData2 mismatch: expected %0h got %0h", check_name, exp_ReadData2, EX_ReadData2);
        if (EX_SignExtImm !== exp_SignExtImm) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_SignExtImm mismatch: expected %0h got %0h", check_name, exp_SignExtImm, EX_SignExtImm);
        if (EX_Rd !== exp_Rd) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Rd mismatch: expected %0h got %0h", check_name, exp_Rd, EX_Rd);
        if (EX_Shamt !== exp_Shamt) $fatal(1, "FAIL: [REQ_EX_STALL] %s EX_Shamt mismatch: expected %0h got %0h", check_name, exp_Shamt, EX_Shamt);
    endtask
    
    // Task to compute expected combinational outputs
    task compute_expected(
        input logic exp_Link,
        input logic exp_RegDst,
        input logic [16:0] exp_SignExtImm_in,
        output logic [1:0] exp_LinkRegDst,
        output logic [31:0] exp_SignExtImm,
        output logic [4:0] exp_Rd,
        output logic [4:0] exp_Shamt
    );
        logic [31:0] sign_extended;
        // Sign extend 17-bit to 32-bit
        sign_extended = {{15{exp_SignExtImm_in[16]}}, exp_SignExtImm_in};
        exp_SignExtImm = sign_extended;
        // EX_LinkRegDst encoding
        if (exp_Link)
            exp_LinkRegDst = 2'b10;
        else if (exp_RegDst)
            exp_LinkRegDst = 2'b01;
        else
            exp_LinkRegDst = 2'b00;
        // EX_Rd and EX_Shamt extracted from the 32-bit sign-extended immediate
        exp_Rd = sign_extended[4:0];
        exp_Shamt = sign_extended[10:6];
    endtask
    
    // Test scenarios
    initial begin
        logic [1:0] exp_LinkRegDst;
        logic [31:0] exp_SignExtImm;
        logic [4:0] exp_Rd, exp_Shamt;
        
        // Test 1: ex_stall_active
        apply_reset();
        load_instruction();
        // Compute expected combinational outputs
        compute_expected(1, 1, 17'h1ABCD, exp_LinkRegDst, exp_SignExtImm, exp_Rd, exp_Shamt);
        // Check loaded values
        check_outputs(1, exp_LinkRegDst, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                      5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1,
                      32'h12345678, 32'h9ABCDEF0, exp_SignExtImm, exp_Rd, exp_Shamt, "ex_stall_active_initial");
        
        // Assert EX_Stall and change inputs
        EX_Stall = 1;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b0;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 5'b0;
        ID_Rt = 5'b0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'b0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'b0;
        ID_ReadData2 = 32'b0;
        ID_SignExtImm = 17'b0;
        @(negedge clock);
        @(negedge clock);
        // Check outputs still hold original values
        check_outputs(1, exp_LinkRegDst, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                      5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1,
                      32'h12345678, 32'h9ABCDEF0, exp_SignExtImm, exp_Rd, exp_Shamt, "ex_stall_active");
        
        // Test 2: ex_stall_with_id_stall
        // Keep EX_Stall asserted, assert ID_Stall
        ID_Stall = 1;
        @(negedge clock);
        @(negedge clock);
        // Check outputs still hold original values
        check_outputs(1, exp_LinkRegDst, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                      5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1,
                      32'h12345678, 32'h9ABCDEF0, exp_SignExtImm, exp_Rd, exp_Shamt, "ex_stall_with_id_stall");
        
        // Test 3: ex_stall_with_flush
        // Keep EX_Stall asserted, assert ID_Flush
        ID_Stall = 0;
        ID_Flush = 1;
        @(negedge clock);
        @(negedge clock);
        // Check outputs still hold original values (EX_Stall overrides flush)
        check_outputs(1, exp_LinkRegDst, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                      5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1,
                      32'h12345678, 32'h9ABCDEF0, exp_SignExtImm, exp_Rd, exp_Shamt, "ex_stall_with_flush");
        
        // Test 4: stall_with_changed_operand
        // Keep EX_Stall asserted, change operand data
        ID_Flush = 0;
        ID_ReadData1 = 32'h11111111;
        ID_ReadData2 = 32'h22222222;
        ID_SignExtImm = 17'h0FFFF;
        @(negedge clock);
        @(negedge clock);
        // Check outputs still hold original values
        check_outputs(1, exp_LinkRegDst, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                      5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1,
                      32'h12345678, 32'h9ABCDEF0, exp_SignExtImm, exp_Rd, exp_Shamt, "stall_with_changed_operand");
        
        // Deassert EX_Stall and verify pipeline advances
        EX_Stall = 0;
        @(negedge clock);
        // Now outputs should reflect the changed inputs
        compute_expected(0, 0, 17'h0FFFF, exp_LinkRegDst, exp_SignExtImm, exp_Rd, exp_Shamt);
        check_outputs(0, exp_LinkRegDst, 0, 5'b0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                      5'b0, 5'b0, 0, 0, 0, 0, 0, 32'b0, 0, 0, 0, 0, 0,
                      32'h11111111, 32'h22222222, exp_SignExtImm, exp_Rd, exp_Shamt, "after_stall_release");
        
        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end
    
endmodule

`timescale 1ns/1ps

module tb_IDEX_Stage;

// Clock and reset
reg clock = 0;
reg reset = 1;

// Control signals
reg ID_Flush, ID_Stall, EX_Stall;
reg ID_Link, ID_RegDst, ID_ALUSrcImm;
reg [4:0] ID_ALUOp;
reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
reg ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right;
reg ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
reg [4:0] ID_Rs, ID_Rt;
reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
reg ID_KernelMode;
reg [31:0] ID_RestartPC;
reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
reg [31:0] ID_ReadData1, ID_ReadData2;
reg [16:0] ID_SignExtImm;

// DUT outputs
wire EX_Link;
wire [1:0] EX_LinkRegDst;
wire EX_ALUSrcImm;
wire [4:0] EX_ALUOp;
wire EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
wire EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right;
wire EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
wire [4:0] EX_Rs, EX_Rt;
wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
wire EX_KernelMode;
wire [31:0] EX_RestartPC;
wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
wire [31:0] EX_ReadData1, EX_ReadData2;
wire [31:0] EX_SignExtImm;
wire [4:0] EX_Rd, EX_Shamt;

// Expected values
reg [31:0] exp_ReadData1, exp_ReadData2;
reg [31:0] exp_RestartPC;
reg [4:0] exp_Rs, exp_Rt;
reg exp_Link, exp_ALUSrcImm, exp_Movn, exp_Movz, exp_LLSC;
reg exp_MemRead, exp_MemWrite, exp_MemByte, exp_MemHalf;
reg exp_MemSignExtend, exp_Left, exp_Right, exp_RegWrite;
reg exp_MemtoReg, exp_ReverseEndian, exp_WantRsByEX, exp_NeedRsByEX;
reg exp_WantRtByEX, exp_NeedRtByEX, exp_KernelMode, exp_IsBDS;
reg exp_Trap, exp_TrapCond, exp_EX_CanErr, exp_M_CanErr;
reg [4:0] exp_ALUOp;
reg [31:0] exp_SignExtImm;
reg [1:0] exp_LinkRegDst;
reg [4:0] exp_Rd, exp_Shamt;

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

// Task to apply stimulus and check outputs
task apply_and_check;
    input [31:0] test_id;
    input [31:0] rd1, rd2;
    input [31:0] restart_pc;
    input [4:0] rs, rt;
    input link, regdst, alusrc;
    input [4:0] aluop;
    input movn, movz, llsc, memread, memwrite;
    input membyte, memhalf, memsignextend, left, right;
    input regwrite, memtoreg, reverseendian;
    input wantrs, needrs, wantrt, needrt;
    input kernelmode, isbds, trap, trapcond, excanerr, mcanerr;
    input [16:0] signextimm;
    input flush, stall_id, stall_ex;
    input [1:0] expected_linkregdst;
    input [4:0] expected_rd, expected_shamt;
    input [31:0] expected_signextimm;
    
    begin
        // Apply stimulus
        ID_ReadData1 = rd1;
        ID_ReadData2 = rd2;
        ID_RestartPC = restart_pc;
        ID_Rs = rs;
        ID_Rt = rt;
        ID_Link = link;
        ID_RegDst = regdst;
        ID_ALUSrcImm = alusrc;
        ID_ALUOp = aluop;
        ID_Movn = movn;
        ID_Movz = movz;
        ID_LLSC = llsc;
        ID_MemRead = memread;
        ID_MemWrite = memwrite;
        ID_MemByte = membyte;
        ID_MemHalf = memhalf;
        ID_MemSignExtend = memsignextend;
        ID_Left = left;
        ID_Right = right;
        ID_RegWrite = regwrite;
        ID_MemtoReg = memtoreg;
        ID_ReverseEndian = reverseendian;
        ID_WantRsByEX = wantrs;
        ID_NeedRsByEX = needrs;
        ID_WantRtByEX = wantrt;
        ID_NeedRtByEX = needrt;
        ID_KernelMode = kernelmode;
        ID_IsBDS = isbds;
        ID_Trap = trap;
        ID_TrapCond = trapcond;
        ID_EX_CanErr = excanerr;
        ID_M_CanErr = mcanerr;
        ID_SignExtImm = signextimm;
        ID_Flush = flush;
        ID_Stall = stall_id;
        EX_Stall = stall_ex;
        
        // Wait for clock edge
        @(posedge clock);
        #1; // Small delay to avoid race
        
        // Check outputs
        if (stall_ex) begin
            // EX_Stall: outputs should hold previous values
            if (EX_ReadData1 !== exp_ReadData1) $fatal(1, "FAIL: Test %0d EX_ReadData1 mismatch during EX_Stall", test_id);
            if (EX_ReadData2 !== exp_ReadData2) $fatal(1, "FAIL: Test %0d EX_ReadData2 mismatch during EX_Stall", test_id);
            if (EX_RestartPC !== exp_RestartPC) $fatal(1, "FAIL: Test %0d EX_RestartPC mismatch during EX_Stall", test_id);
            if (EX_Rs !== exp_Rs) $fatal(1, "FAIL: Test %0d EX_Rs mismatch during EX_Stall", test_id);
            if (EX_Rt !== exp_Rt) $fatal(1, "FAIL: Test %0d EX_Rt mismatch during EX_Stall", test_id);
            if (EX_Link !== exp_Link) $fatal(1, "FAIL: Test %0d EX_Link mismatch during EX_Stall", test_id);
            if (EX_ALUSrcImm !== exp_ALUSrcImm) $fatal(1, "FAIL: Test %0d EX_ALUSrcImm mismatch during EX_Stall", test_id);
            if (EX_ALUOp !== exp_ALUOp) $fatal(1, "FAIL: Test %0d EX_ALUOp mismatch during EX_Stall", test_id);
            if (EX_Movn !== exp_Movn) $fatal(1, "FAIL: Test %0d EX_Movn mismatch during EX_Stall", test_id);
            if (EX_Movz !== exp_Movz) $fatal(1, "FAIL: Test %0d EX_Movz mismatch during EX_Stall", test_id);
            if (EX_LLSC !== exp_LLSC) $fatal(1, "FAIL: Test %0d EX_LLSC mismatch during EX_Stall", test_id);
            if (EX_MemRead !== exp_MemRead) $fatal(1, "FAIL: Test %0d EX_MemRead mismatch during EX_Stall", test_id);
            if (EX_MemWrite !== exp_MemWrite) $fatal(1, "FAIL: Test %0d EX_MemWrite mismatch during EX_Stall", test_id);
            if (EX_MemByte !== exp_MemByte) $fatal(1, "FAIL: Test %0d EX_MemByte mismatch during EX_Stall", test_id);
            if (EX_MemHalf !== exp_MemHalf) $fatal(1, "FAIL: Test %0d EX_MemHalf mismatch during EX_Stall", test_id);
            if (EX_MemSignExtend !== exp_MemSignExtend) $fatal(1, "FAIL: Test %0d EX_MemSignExtend mismatch during EX_Stall", test_id);
            if (EX_Left !== exp_Left) $fatal(1, "FAIL: Test %0d EX_Left mismatch during EX_Stall", test_id);
            if (EX_Right !== exp_Right) $fatal(1, "FAIL: Test %0d EX_Right mismatch during EX_Stall", test_id);
            if (EX_RegWrite !== exp_RegWrite) $fatal(1, "FAIL: Test %0d EX_RegWrite mismatch during EX_Stall", test_id);
            if (EX_MemtoReg !== exp_MemtoReg) $fatal(1, "FAIL: Test %0d EX_MemtoReg mismatch during EX_Stall", test_id);
            if (EX_ReverseEndian !== exp_ReverseEndian) $fatal(1, "FAIL: Test %0d EX_ReverseEndian mismatch during EX_Stall", test_id);
            if (EX_WantRsByEX !== exp_WantRsByEX) $fatal(1, "FAIL: Test %0d EX_WantRsByEX mismatch during EX_Stall", test_id);
            if (EX_NeedRsByEX !== exp_NeedRsByEX) $fatal(1, "FAIL: Test %0d EX_NeedRsByEX mismatch during EX_Stall", test_id);
            if (EX_WantRtByEX !== exp_WantRtByEX) $fatal(1, "FAIL: Test %0d EX_WantRtByEX mismatch during EX_Stall", test_id);
            if (EX_NeedRtByEX !== exp_NeedRtByEX) $fatal(1, "FAIL: Test %0d EX_NeedRtByEX mismatch during EX_Stall", test_id);
            if (EX_KernelMode !== exp_KernelMode) $fatal(1, "FAIL: Test %0d EX_KernelMode mismatch during EX_Stall", test_id);
            if (EX_IsBDS !== exp_IsBDS) $fatal(1, "FAIL: Test %0d EX_IsBDS mismatch during EX_Stall", test_id);
            if (EX_Trap !== exp_Trap) $fatal(1, "FAIL: Test %0d EX_Trap mismatch during EX_Stall", test_id);
            if (EX_TrapCond !== exp_TrapCond) $fatal(1, "FAIL: Test %0d EX_TrapCond mismatch during EX_Stall", test_id);
            if (EX_EX_CanErr !== exp_EX_CanErr) $fatal(1, "FAIL: Test %0d EX_EX_CanErr mismatch during EX_Stall", test_id);
            if (EX_M_CanErr !== exp_M_CanErr) $fatal(1, "FAIL: Test %0d EX_M_CanErr mismatch during EX_Stall", test_id);
            if (EX_SignExtImm !== exp_SignExtImm) $fatal(1, "FAIL: Test %0d EX_SignExtImm mismatch during EX_Stall", test_id);
            if (EX_LinkRegDst !== exp_LinkRegDst) $fatal(1, "FAIL: Test %0d EX_LinkRegDst mismatch during EX_Stall", test_id);
            if (EX_Rd !== exp_Rd) $fatal(1, "FAIL: Test %0d EX_Rd mismatch during EX_Stall", test_id);
            if (EX_Shamt !== exp_Shamt) $fatal(1, "FAIL: Test %0d EX_Shamt mismatch during EX_Stall", test_id);
        end
        else if (flush || reset) begin
            // Flush or reset: outputs should be zero
            if (EX_ReadData1 !== 32'h0) $fatal(1, "FAIL: Test %0d EX_ReadData1 not zero after flush/reset", test_id);
            if (EX_ReadData2 !== 32'h0) $fatal(1, "FAIL: Test %0d EX_ReadData2 not zero after flush/reset", test_id);
            if (EX_RestartPC !== 32'h0) $fatal(1, "FAIL: Test %0d EX_RestartPC not zero after flush/reset", test_id);
            if (EX_Rs !== 5'h0) $fatal(1, "FAIL: Test %0d EX_Rs not zero after flush/reset", test_id);
            if (EX_Rt !== 5'h0) $fatal(1, "FAIL: Test %0d EX_Rt not zero after flush/reset", test_id);
            if (EX_Link !== 1'b0) $fatal(1, "FAIL: Test %0d EX_Link not zero after flush/reset", test_id);
            if (EX_ALUSrcImm !== 1'b0) $fatal(1, "FAIL: Test %0d EX_ALUSrcImm not zero after flush/reset", test_id);
            if (EX_ALUOp !== 5'h0) $fatal(1, "FAIL: Test %0d EX_ALUOp not zero after flush/reset", test_id);
            if (EX_Movn !== 1'b0) $fatal(1, "FAIL: Test %0d EX_Movn not zero after flush/reset", test_id);
            if (EX_Movz !== 1'b0) $fatal(1, "FAIL: Test %0d EX_Movz not zero after flush/reset", test_id);
            if (EX_LLSC !== 1'b0) $fatal(1, "FAIL: Test %0d EX_LLSC not zero after flush/reset", test_id);
            if (EX_MemRead !== 1'b0) $fatal(1, "FAIL: Test %0d EX_MemRead not zero after flush/reset", test_id);
            if (EX_MemWrite !== 1'b0) $fatal(1, "FAIL: Test %0d EX_MemWrite not zero after flush/reset", test_id);
            if (EX_MemByte !== 1'b0) $fatal(1, "FAIL: Test %0d EX_MemByte not zero after flush/reset", test_id);
            if (EX_MemHalf !== 1'b0) $fatal(1, "FAIL: Test %0d EX_MemHalf not zero after flush/reset", test_id);
            if (EX_MemSignExtend !== 1'b0) $fatal(1, "FAIL: Test %0d EX_MemSignExtend not zero after flush/reset", test_id);
            if (EX_Left !== 1'b0) $fatal(1, "FAIL: Test %0d EX_Left not zero after flush/reset", test_id);
            if (EX_Right !== 1'b0) $fatal(1, "FAIL: Test %0d EX_Right not zero after flush/reset", test_id);
            if (EX_RegWrite !== 1'b0) $fatal(1, "FAIL: Test %0d EX_RegWrite not zero after flush/reset", test_id);
            if (EX_MemtoReg !== 1'b0) $fatal(1, "FAIL: Test %0d EX_MemtoReg not zero after flush/reset", test_id);
            if (EX_ReverseEndian !== 1'b0) $fatal(1, "FAIL: Test %0d EX_ReverseEndian not zero after flush/reset", test_id);
            if (EX_WantRsByEX !== 1'b0) $fatal(1, "FAIL: Test %0d EX_WantRsByEX not zero after flush/reset", test_id);
            if (EX_NeedRsByEX !== 1'b0) $fatal(1, "FAIL: Test %0d EX_NeedRsByEX not zero after flush/reset", test_id);
            if (EX_WantRtByEX !== 1'b0) $fatal(1, "FAIL: Test %0d EX_WantRtByEX not zero after flush/reset", test_id);
            if (EX_NeedRtByEX !== 1'b0) $fatal(1, "FAIL: Test %0d EX_NeedRtByEX not zero after flush/reset", test_id);
            if (EX_KernelMode !== 1'b0) $fatal(1, "FAIL: Test %0d EX_KernelMode not zero after flush/reset", test_id);
            if (EX_IsBDS !== 1'b0) $fatal(1, "FAIL: Test %0d EX_IsBDS not zero after flush/reset", test_id);
            if (EX_Trap !== 1'b0) $fatal(1, "FAIL: Test %0d EX_Trap not zero after flush/reset", test_id);
            if (EX_TrapCond !== 1'b0) $fatal(1, "FAIL: Test %0d EX_TrapCond not zero after flush/reset", test_id);
            if (EX_EX_CanErr !== 1'b0) $fatal(1, "FAIL: Test %0d EX_EX_CanErr not zero after flush/reset", test_id);
            if (EX_M_CanErr !== 1'b0) $fatal(1, "FAIL: Test %0d EX_M_CanErr not zero after flush/reset", test_id);
            if (EX_SignExtImm !== 32'h0) $fatal(1, "FAIL: Test %0d EX_SignExtImm not zero after flush/reset", test_id);
            if (EX_LinkRegDst !== 2'b00) $fatal(1, "FAIL: Test %0d EX_LinkRegDst not zero after flush/reset", test_id);
            if (EX_Rd !== 5'h0) $fatal(1, "FAIL: Test %0d EX_Rd not zero after flush/reset", test_id);
            if (EX_Shamt !== 5'h0) $fatal(1, "FAIL: Test %0d EX_Shamt not zero after flush/reset", test_id);
        end
        else begin
            // Normal operation: check against expected values
            if (EX_ReadData1 !== rd1) $fatal(1, "FAIL: Test %0d EX_ReadData1 mismatch", test_id);
            if (EX_ReadData2 !== rd2) $fatal(1, "FAIL: Test %0d EX_ReadData2 mismatch", test_id);
            if (EX_RestartPC !== restart_pc) $fatal(1, "FAIL: Test %0d EX_RestartPC mismatch", test_id);
            if (EX_Rs !== rs) $fatal(1, "FAIL: Test %0d EX_Rs mismatch", test_id);
            if (EX_Rt !== rt) $fatal(1, "FAIL: Test %0d EX_Rt mismatch", test_id);
            if (EX_Link !== link) $fatal(1, "FAIL: Test %0d EX_Link mismatch", test_id);
            if (EX_ALUSrcImm !== alusrc) $fatal(1, "FAIL: Test %0d EX_ALUSrcImm mismatch", test_id);
            if (EX_ALUOp !== aluop) $fatal(1, "FAIL: Test %0d EX_ALUOp mismatch", test_id);
            if (EX_Movn !== movn) $fatal(1, "FAIL: Test %0d EX_Movn mismatch", test_id);
            if (EX_Movz !== movz) $fatal(1, "FAIL: Test %0d EX_Movz mismatch", test_id);
            if (EX_LLSC !== llsc) $fatal(1, "FAIL: Test %0d EX_LLSC mismatch", test_id);
            if (EX_MemRead !== memread) $fatal(1, "FAIL: Test %0d EX_MemRead mismatch", test_id);
            if (EX_MemWrite !== memwrite) $fatal(1, "FAIL: Test %0d EX_MemWrite mismatch", test_id);
            if (EX_MemByte !== membyte) $fatal(1, "FAIL: Test %0d EX_MemByte mismatch", test_id);
            if (EX_MemHalf !== memhalf) $fatal(1, "FAIL: Test %0d EX_MemHalf mismatch", test_id);
            if (EX_MemSignExtend !== memsignextend) $fatal(1, "FAIL: Test %0d EX_MemSignExtend mismatch", test_id);
            if (EX_Left !== left) $fatal(1, "FAIL: Test %0d EX_Left mismatch", test_id);
            if (EX_Right !== right) $fatal(1, "FAIL: Test %0d EX_Right mismatch", test_id);
            if (EX_RegWrite !== regwrite) $fatal(1, "FAIL: Test %0d EX_RegWrite mismatch", test_id);
            if (EX_MemtoReg !== memtoreg) $fatal(1, "FAIL: Test %0d EX_MemtoReg mismatch", test_id);
            if (EX_ReverseEndian !== reverseendian) $fatal(1, "FAIL: Test %0d EX_ReverseEndian mismatch", test_id);
            if (EX_WantRsByEX !== wantrs) $fatal(1, "FAIL: Test %0d EX_WantRsByEX mismatch", test_id);
            if (EX_NeedRsByEX !== needrs) $fatal(1, "FAIL: Test %0d EX_NeedRsByEX mismatch", test_id);
            if (EX_WantRtByEX !== wantrt) $fatal(1, "FAIL: Test %0d EX_WantRtByEX mismatch", test_id);
            if (EX_NeedRtByEX !== needrt) $fatal(1, "FAIL: Test %0d EX_NeedRtByEX mismatch", test_id);
            if (EX_KernelMode !== kernelmode) $fatal(1, "FAIL: Test %0d EX_KernelMode mismatch", test_id);
            if (EX_IsBDS !== isbds) $fatal(1, "FAIL: Test %0d EX_IsBDS mismatch", test_id);
            if (EX_Trap !== trap) $fatal(1, "FAIL: Test %0d EX_Trap mismatch", test_id);
            if (EX_TrapCond !== trapcond) $fatal(1, "FAIL: Test %0d EX_TrapCond mismatch", test_id);
            if (EX_EX_CanErr !== excanerr) $fatal(1, "FAIL: Test %0d EX_EX_CanErr mismatch", test_id);
            if (EX_M_CanErr !== mcanerr) $fatal(1, "FAIL: Test %0d EX_M_CanErr mismatch", test_id);
            if (EX_SignExtImm !== expected_signextimm) $fatal(1, "FAIL: Test %0d EX_SignExtImm mismatch", test_id);
            if (EX_LinkRegDst !== expected_linkregdst) $fatal(1, "FAIL: Test %0d EX_LinkRegDst mismatch", test_id);
            if (EX_Rd !== expected_rd) $fatal(1, "FAIL: Test %0d EX_Rd mismatch", test_id);
            if (EX_Shamt !== expected_shamt) $fatal(1, "FAIL: Test %0d EX_Shamt mismatch", test_id);
        end
        
        // Update expected values for next cycle
        if (!stall_ex && !flush && !reset) begin
            exp_ReadData1 = rd1;
            exp_ReadData2 = rd2;
            exp_RestartPC = restart_pc;
            exp_Rs = rs;
            exp_Rt = rt;
            exp_Link = link;
            exp_ALUSrcImm = alusrc;
            exp_ALUOp = aluop;
            exp_Movn = movn;
            exp_Movz = movz;
            exp_LLSC = llsc;
            exp_MemRead = memread;
            exp_MemWrite = memwrite;
            exp_MemByte = membyte;
            exp_MemHalf = memhalf;
            exp_MemSignExtend = memsignextend;
            exp_Left = left;
            exp_Right = right;
            exp_RegWrite = regwrite;
            exp_MemtoReg = memtoreg;
            exp_ReverseEndian = reverseendian;
            exp_WantRsByEX = wantrs;
            exp_NeedRsByEX = needrs;
            exp_WantRtByEX = wantrt;
            exp_NeedRtByEX = needrt;
            exp_KernelMode = kernelmode;
            exp_IsBDS = isbds;
            exp_Trap = trap;
            exp_TrapCond = trapcond;
            exp_EX_CanErr = excanerr;
            exp_M_CanErr = mcanerr;
            exp_SignExtImm = expected_signextimm;
            exp_LinkRegDst = expected_linkregdst;
            exp_Rd = expected_rd;
            exp_Shamt = expected_shamt;
        end
        else if (flush || reset) begin
            exp_ReadData1 = 32'h0;
            exp_ReadData2 = 32'h0;
            exp_RestartPC = 32'h0;
            exp_Rs = 5'h0;
            exp_Rt = 5'h0;
            exp_Link = 1'b0;
            exp_ALUSrcImm = 1'b0;
            exp_ALUOp = 5'h0;
            exp_Movn = 1'b0;
            exp_Movz = 1'b0;
            exp_LLSC = 1'b0;
            exp_MemRead = 1'b0;
            exp_MemWrite = 1'b0;
            exp_MemByte = 1'b0;
            exp_MemHalf = 1'b0;
            exp_MemSignExtend = 1'b0;
            exp_Left = 1'b0;
            exp_Right = 1'b0;
            exp_RegWrite = 1'b0;
            exp_MemtoReg = 1'b0;
            exp_ReverseEndian = 1'b0;
            exp_WantRsByEX = 1'b0;
            exp_NeedRsByEX = 1'b0;
            exp_WantRtByEX = 1'b0;
            exp_NeedRtByEX = 1'b0;
            exp_KernelMode = 1'b0;
            exp_IsBDS = 1'b0;
            exp_Trap = 1'b0;
            exp_TrapCond = 1'b0;
            exp_EX_CanErr = 1'b0;
            exp_M_CanErr = 1'b0;
            exp_SignExtImm = 32'h0;
            exp_LinkRegDst = 2'b00;
            exp_Rd = 5'h0;
            exp_Shamt = 5'h0;
        end
    end
endtask

// Helper function to compute expected sign-extended immediate
function [31:0] compute_signext;
    input [16:0] imm;
    begin
        compute_signext = {{15{imm[16]}}, imm};
    end
endfunction

// Helper function to compute expected LinkRegDst
function [1:0] compute_linkregdst;
    input link;
    input regdst;
    begin
        if (link)
            compute_linkregdst = 2'b10;
        else if (regdst)
            compute_linkregdst = 2'b01;
        else
            compute_linkregdst = 2'b00;
    end
endfunction

// Helper function to compute expected Rd
function [4:0] compute_rd;
    input [16:0] imm;
    begin
        compute_rd = imm[16:12];
    end
endfunction

// Helper function to compute expected Shamt
function [4:0] compute_shamt;
    input [16:0] imm;
    begin
        compute_shamt = imm[11:7];
    end
endfunction

// Test sequence
initial begin
    // Initialize inputs
    ID_Flush = 0;
    ID_Stall = 0;
    EX_Stall = 0;
    ID_Link = 0;
    ID_RegDst = 0;
    ID_ALUSrcImm = 0;
    ID_ALUOp = 5'h0;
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
    ID_Rs = 5'h0;
    ID_Rt = 5'h0;
    ID_WantRsByEX = 0;
    ID_NeedRsByEX = 0;
    ID_WantRtByEX = 0;
    ID_NeedRtByEX = 0;
    ID_KernelMode = 0;
    ID_RestartPC = 32'h0;
    ID_IsBDS = 0;
    ID_Trap = 0;
    ID_TrapCond = 0;
    ID_EX_CanErr = 0;
    ID_M_CanErr = 0;
    ID_ReadData1 = 32'h0;
    ID_ReadData2 = 32'h0;
    ID_SignExtImm = 17'h0;
    
    // Initialize expected values
    exp_ReadData1 = 32'h0;
    exp_ReadData2 = 32'h0;
    exp_RestartPC = 32'h0;
    exp_Rs = 5'h0;
    exp_Rt = 5'h0;
    exp_Link = 0;
    exp_ALUSrcImm = 0;
    exp_ALUOp = 5'h0;
    exp_Movn = 0;
    exp_Movz = 0;
    exp_LLSC = 0;
    exp_MemRead = 0;
    exp_MemWrite = 0;
    exp_MemByte = 0;
    exp_MemHalf = 0;
    exp_MemSignExtend = 0;
    exp_Left = 0;
    exp_Right = 0;
    exp_RegWrite = 0;
    exp_MemtoReg = 0;
    exp_ReverseEndian = 0;
    exp_WantRsByEX = 0;
    exp_NeedRsByEX = 0;
    exp_WantRtByEX = 0;
    exp_NeedRtByEX = 0;
    exp_KernelMode = 0;
    exp_IsBDS = 0;
    exp_Trap = 0;
    exp_TrapCond = 0;
    exp_EX_CanErr = 0;
    exp_M_CanErr = 0;
    exp_SignExtImm = 32'h0;
    exp_LinkRegDst = 2'b00;
    exp_Rd = 5'h0;
    exp_Shamt = 5'h0;
    
    // Apply reset
    reset = 1;
    #20;
    reset = 0;
    
    // Test 1: Basic operation with all signals set
    apply_and_check(1, 32'hDEADBEEF, 32'hCAFEBABE, 32'h12345678, 5'h1A, 5'h1B,
                    1'b1, 1'b1, 1'b1, 5'h0F, 1'b1, 1'b0, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    17'h1ABCD, 0, 0, 0,
                    2'b10, 5'h1A, 5'h1B, 32'h1ABCD);
    
    // Test 2: Sign extension with negative immediate
    apply_and_check(2, 32'h11111111, 32'h22222222, 32'h33333333, 5'h02, 5'h03,
                    1'b0, 1'b0, 1'b0, 5'h05, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h1FFFF, 0, 0, 0,
                    2'b00, 5'h1F, 5'h1F, 32'hFFFFFFFF);
    
    // Test 3: EX_Stall holds previous values
    apply_and_check(3, 32'hAAAAAAAA, 32'hBBBBBBBB, 32'hCCCCCCCC, 5'h04, 5'h05,
                    1'b1, 1'b0, 1'b1, 5'h0A, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0,
                    1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                    1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                    17'h0AAAA, 0, 0, 1,
                    2'b10, 5'h0A, 5'h0A, 32'h0AAAA);
    
    // Test 4: ID_Stall (should not affect outputs, but inputs are captured)
    apply_and_check(4, 32'h12345678, 32'h9ABCDEF0, 32'h0F0F0F0F, 5'h06, 5'h07,
                    1'b0, 1'b1, 1'b0, 5'h03, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1,
                    1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    17'h0FFFF, 0, 1, 0,
                    2'b01, 5'h0F, 5'h1F, 32'h0FFFF);
    
    // Test 5: Flush clears outputs
    apply_and_check(5, 32'hDEADBEEF, 32'hCAFEBABE, 32'h12345678, 5'h08, 5'h09,
                    1'b1, 1'b1, 1'b1, 5'h07, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    17'h1ABCD, 1, 0, 0,
                    2'b10, 5'h1A, 5'h1B, 32'h1ABCD);
    
    // Test 6: After flush, normal operation resumes
    apply_and_check(6, 32'h11111111, 32'h22222222, 32'h33333333, 5'h0A, 5'h0B,
                    1'b0, 1'b0, 1'b0, 5'h01, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h00001, 0, 0, 0,
                    2'b00, 5'h00, 5'h00, 32'h00001);
    
    // Test 7: LinkRegDst encoding - link=0, regdst=0 (rt)
    apply_and_check(7, 32'h0, 32'h0, 32'h0, 5'h0C, 5'h0D,
                    1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h00000, 0, 0, 0,
                    2'b00, 5'h00, 5'h00, 32'h00000);
    
    // Test 8: LinkRegDst encoding - link=0, regdst=1 (rd)
    apply_and_check(8, 32'h0, 32'h0, 32'h0, 5'h0E, 5'h0F,
                    1'b0, 1'b1, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h00000, 0, 0, 0,
                    2'b01, 5'h00, 5'h00, 32'h00000);
    
    // Test 9: LinkRegDst encoding - link=1 (link)
    apply_and_check(9, 32'h0, 32'h0, 32'h0, 5'h10, 5'h11,
                    1'b1, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h00000, 0, 0, 0,
                    2'b10, 5'h00, 5'h00, 32'h00000);
    
    // Test 10: Rd and Shamt extraction
    apply_and_check(10, 32'h0, 32'h0, 32'h0, 5'h12, 5'h13,
                    1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h0ABCD, 0, 0, 0,
                    2'b00, 5'h0A, 5'h0B, 32'h0ABCD);
    
    // Test 11: Reset during operation
    reset = 1;
    #20;
    reset = 0;
    
    // Check reset values
    if (EX_ReadData1 !== 32'h0) $fatal(1, "FAIL: Reset EX_ReadData1 not zero");
    if (EX_ReadData2 !== 32'h0) $fatal(1, "FAIL: Reset EX_ReadData2 not zero");
    if (EX_RestartPC !== 32'h0) $fatal(1, "FAIL: Reset EX_RestartPC not zero");
    if (EX_Rs !== 5'h0) $fatal(1, "FAIL: Reset EX_Rs not zero");
    if (EX_Rt !== 5'h0) $fatal(1, "FAIL: Reset EX_Rt not zero");
    if (EX_Link !== 1'b0) $fatal(1, "FAIL: Reset EX_Link not zero");
    if (EX_ALUSrcImm !== 1'b0) $fatal(1, "FAIL: Reset EX_ALUSrcImm not zero");
    if (EX_ALUOp !== 5'h0) $fatal(1, "FAIL: Reset EX_ALUOp not zero");
    if (EX_Movn !== 1'b0) $fatal(1, "FAIL: Reset EX_Movn not zero");
    if (EX_Movz !== 1'b0) $fatal(1, "FAIL: Reset EX_Movz not zero");
    if (EX_LLSC !== 1'b0) $fatal(1, "FAIL: Reset EX_LLSC not zero");
    if (EX_MemRead !== 1'b0) $fatal(1, "FAIL: Reset EX_MemRead not zero");
    if (EX_MemWrite !== 1'b0) $fatal(1, "FAIL: Reset EX_MemWrite not zero");
    if (EX_MemByte !== 1'b0) $fatal(1, "FAIL: Reset EX_MemByte not zero");
    if (EX_MemHalf !== 1'b0) $fatal(1, "FAIL: Reset EX_MemHalf not zero");
    if (EX_MemSignExtend !== 1'b0) $fatal(1, "FAIL: Reset EX_MemSignExtend not zero");
    if (EX_Left !== 1'b0) $fatal(1, "FAIL: Reset EX_Left not zero");
    if (EX_Right !== 1'b0) $fatal(1, "FAIL: Reset EX_Right not zero");
    if (EX_RegWrite !== 1'b0) $fatal(1, "FAIL: Reset EX_RegWrite not zero");
    if (EX_MemtoReg !== 1'b0) $fatal(1, "FAIL: Reset EX_MemtoReg not zero");
    if (EX_ReverseEndian !== 1'b0) $fatal(1, "FAIL: Reset EX_ReverseEndian not zero");
    if (EX_WantRsByEX !== 1'b0) $fatal(1, "FAIL: Reset EX_WantRsByEX not zero");
    if (EX_NeedRsByEX !== 1'b0) $fatal(1, "FAIL: Reset EX_NeedRsByEX not zero");
    if (EX_WantRtByEX !== 1'b0) $fatal(1, "FAIL: Reset EX_WantRtByEX not zero");
    if (EX_NeedRtByEX !== 1'b0) $fatal(1, "FAIL: Reset EX_NeedRtByEX not zero");
    if (EX_KernelMode !== 1'b0) $fatal(1, "FAIL: Reset EX_KernelMode not zero");
    if (EX_IsBDS !== 1'b0) $fatal(1, "FAIL: Reset EX_IsBDS not zero");
    if (EX_Trap !== 1'b0) $fatal(1, "FAIL: Reset EX_Trap not zero");
    if (EX_TrapCond !== 1'b0) $fatal(1, "FAIL: Reset EX_TrapCond not zero");
    if (EX_EX_CanErr !== 1'b0) $fatal(1, "FAIL: Reset EX_EX_CanErr not zero");
    if (EX_M_CanErr !== 1'b0) $fatal(1, "FAIL: Reset EX_M_CanErr not zero");
    if (EX_SignExtImm !== 32'h0) $fatal(1, "FAIL: Reset EX_SignExtImm not zero");
    if (EX_LinkRegDst !== 2'b00) $fatal(1, "FAIL: Reset EX_LinkRegDst not zero");
    if (EX_Rd !== 5'h0) $fatal(1, "FAIL: Reset EX_Rd not zero");
    if (EX_Shamt !== 5'h0) $fatal(1, "FAIL: Reset EX_Shamt not zero");
    
    // Test 12: Normal operation after reset
    apply_and_check(12, 32'h55555555, 32'h66666666, 32'h77777777, 5'h14, 5'h15,
                    1'b1, 1'b1, 1'b0, 5'h02, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                    1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                    17'h0AAAA, 0, 0, 0,
                    2'b10, 5'h0A, 5'h0A, 32'h0AAAA);
    
    // Test 13: EX_Stall after normal operation
    apply_and_check(13, 32'h88888888, 32'h99999999, 32'hAAAAAAAA, 5'h16, 5'h17,
                    1'b0, 1'b0, 1'b1, 5'h04, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                    1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    17'h0BBBB, 0, 0, 1,
                    2'b00, 5'h0B, 5'h0B, 32'h0BBBB);
    
    // Test 14: After EX_Stall, new data should be captured
    apply_and_check(14, 32'hCCCCCCCC, 32'hDDDDDDDD, 32'hEEEEEEEE, 5'h18, 5'h19,
                    1'b1, 1'b0, 1'b0, 5'h06, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h0CCCC, 0, 0, 0,
                    2'b10, 5'h0C, 5'h0C, 32'h0CCCC);
    
    // Test 15: Flush with EX_Stall (flush should take priority)
    apply_and_check(15, 32'hFFFFFFFF, 32'hEEEEEEEE, 32'hDDDDDDDD, 5'h1A, 5'h1B,
                    1'b1, 1'b1, 1'b1, 5'h08, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    17'h1FFFF, 1, 0, 1,
                    2'b10, 5'h1F, 5'h1F, 32'hFFFFFFFF);
    
    // Test 16: ID_Stall with EX_Stall (both stalls)
    apply_and_check(16, 32'h12345678, 32'h9ABCDEF0, 32'h0F0F0F0F, 5'h1C, 5'h1D,
                    1'b0, 1'b1, 1'b0, 5'h01, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1,
                    1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                    17'h0ABCD, 0, 1, 1,
                    2'b01, 5'h0A, 5'h0B, 32'h0ABCD);
    
    // Test 17: All zeros
    apply_and_check(17, 32'h0, 32'h0, 32'h0, 5'h00, 5'h00,
                    1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h00000, 0, 0, 0,
                    2'b00, 5'h00, 5'h00, 32'h00000);
    
    // Test 18: All ones
    apply_and_check(18, 32'hFFFFFFFF, 32'hFFFFFFFF, 32'hFFFFFFFF, 5'h1F, 5'h1F,
                    1'b1, 1'b1, 1'b1, 5'h1F, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                    17'h1FFFF, 0, 0, 0,
                    2'b10, 5'h1F, 5'h1F, 32'hFFFFFFFF);
    
    // Test 19: Sign extension with positive immediate
    apply_and_check(19, 32'h0, 32'h0, 32'h0, 5'h00, 5'h00,
                    1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h07FFF, 0, 0, 0,
                    2'b00, 5'h07, 5'h1F, 32'h07FFF);
    
    // Test 20: Sign extension with negative immediate
    apply_and_check(20, 32'h0, 32'h0, 32'h0, 5'h00, 5'h00,
                    1'b0, 1'b0, 1'b0, 5'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                    17'h18000, 0, 0, 0,
                    2'b00, 5'h18, 5'h00, 32'hFFFF8000);
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

`timescale 1ns/1ps

module tb_IDEX_Stage;

// DUT signals
reg clock;
reg reset;
reg ID_Flush;
reg ID_Stall;
reg EX_Stall;
reg ID_Link;
reg ID_RegDst;
reg ID_ALUSrcImm;
reg [4:0] ID_ALUOp;
reg ID_Movn;
reg ID_Movz;
reg ID_LLSC;
reg ID_MemRead;
reg ID_MemWrite;
reg ID_MemByte;
reg ID_MemHalf;
reg ID_MemSignExtend;
reg ID_Left;
reg ID_Right;
reg ID_RegWrite;
reg ID_MemtoReg;
reg ID_ReverseEndian;
reg [4:0] ID_Rs;
reg [4:0] ID_Rt;
reg ID_WantRsByEX;
reg ID_NeedRsByEX;
reg ID_WantRtByEX;
reg ID_NeedRtByEX;
reg ID_KernelMode;
reg [31:0] ID_RestartPC;
reg ID_IsBDS;
reg ID_Trap;
reg ID_TrapCond;
reg ID_EX_CanErr;
reg ID_M_CanErr;
reg [31:0] ID_ReadData1;
reg [31:0] ID_ReadData2;
reg [16:0] ID_SignExtImm;

wire EX_Link;
wire [1:0] EX_LinkRegDst;
wire EX_ALUSrcImm;
wire [4:0] EX_ALUOp;
wire EX_Movn;
wire EX_Movz;
wire EX_LLSC;
wire EX_MemRead;
wire EX_MemWrite;
wire EX_MemByte;
wire EX_MemHalf;
wire EX_MemSignExtend;
wire EX_Left;
wire EX_Right;
wire EX_RegWrite;
wire EX_MemtoReg;
wire EX_ReverseEndian;
wire [4:0] EX_Rs;
wire [4:0] EX_Rt;
wire EX_WantRsByEX;
wire EX_NeedRsByEX;
wire EX_WantRtByEX;
wire EX_NeedRtByEX;
wire EX_KernelMode;
wire [31:0] EX_RestartPC;
wire EX_IsBDS;
wire EX_Trap;
wire EX_TrapCond;
wire EX_EX_CanErr;
wire EX_M_CanErr;
wire [31:0] EX_ReadData1;
wire [31:0] EX_ReadData2;
wire [31:0] EX_SignExtImm;
wire [4:0] EX_Rd;
wire [4:0] EX_Shamt;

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
initial clock = 0;
always #5 clock = ~clock;

// Task to apply reset
task apply_reset;
    begin
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 0;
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
        ID_Rs = 0;
        ID_Rt = 0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;
        @(negedge clock);
        reset = 0;
    end
endtask

// Task to set all inputs to non-zero values
task set_inputs_nonzero;
    begin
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
        ID_SignExtImm = 17'h1A2B3;
    end
endtask

// Task to set all inputs to zero
task set_inputs_zero;
    begin
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 0;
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
        ID_Rs = 0;
        ID_Rt = 0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;
    end
endtask

// Task to check all outputs are zero
task check_all_zero;
    begin
        if (EX_Link !== 0) $fatal(1, "[REQ_RESET] EX_Link not zero");
        if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_RESET] EX_LinkRegDst not zero");
        if (EX_ALUSrcImm !== 0) $fatal(1, "[REQ_RESET] EX_ALUSrcImm not zero");
        if (EX_ALUOp !== 0) $fatal(1, "[REQ_RESET] EX_ALUOp not zero");
        if (EX_Movn !== 0) $fatal(1, "[REQ_RESET] EX_Movn not zero");
        if (EX_Movz !== 0) $fatal(1, "[REQ_RESET] EX_Movz not zero");
        if (EX_LLSC !== 0) $fatal(1, "[REQ_RESET] EX_LLSC not zero");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_RESET] EX_MemRead not zero");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_RESET] EX_MemWrite not zero");
        if (EX_MemByte !== 0) $fatal(1, "[REQ_RESET] EX_MemByte not zero");
        if (EX_MemHalf !== 0) $fatal(1, "[REQ_RESET] EX_MemHalf not zero");
        if (EX_MemSignExtend !== 0) $fatal(1, "[REQ_RESET] EX_MemSignExtend not zero");
        if (EX_Left !== 0) $fatal(1, "[REQ_RESET] EX_Left not zero");
        if (EX_Right !== 0) $fatal(1, "[REQ_RESET] EX_Right not zero");
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_RESET] EX_RegWrite not zero");
        if (EX_MemtoReg !== 0) $fatal(1, "[REQ_RESET] EX_MemtoReg not zero");
        if (EX_ReverseEndian !== 0) $fatal(1, "[REQ_RESET] EX_ReverseEndian not zero");
        if (EX_Rs !== 0) $fatal(1, "[REQ_RESET] EX_Rs not zero");
        if (EX_Rt !== 0) $fatal(1, "[REQ_RESET] EX_Rt not zero");
        if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRsByEX not zero");
        if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRsByEX not zero");
        if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRtByEX not zero");
        if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRtByEX not zero");
        if (EX_KernelMode !== 0) $fatal(1, "[REQ_RESET] EX_KernelMode not zero");
        if (EX_RestartPC !== 0) $fatal(1, "[REQ_RESET] EX_RestartPC not zero");
        if (EX_IsBDS !== 0) $fatal(1, "[REQ_RESET] EX_IsBDS not zero");
        if (EX_Trap !== 0) $fatal(1, "[REQ_RESET] EX_Trap not zero");
        if (EX_TrapCond !== 0) $fatal(1, "[REQ_RESET] EX_TrapCond not zero");
        if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_EX_CanErr not zero");
        if (EX_M_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_M_CanErr not zero");
        if (EX_ReadData1 !== 0) $fatal(1, "[REQ_RESET] EX_ReadData1 not zero");
        if (EX_ReadData2 !== 0) $fatal(1, "[REQ_RESET] EX_ReadData2 not zero");
        if (EX_SignExtImm !== 0) $fatal(1, "[REQ_RESET] EX_SignExtImm not zero");
        if (EX_Rd !== 0) $fatal(1, "[REQ_RESET] EX_Rd not zero");
        if (EX_Shamt !== 0) $fatal(1, "[REQ_RESET] EX_Shamt not zero");
    end
endtask

// Task to check normal pass-through
task check_normal_pass;
    begin
        if (EX_Link !== ID_Link) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ALUSrcImm mismatch");
        if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ALUOp mismatch");
        if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Movn mismatch");
        if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Movz mismatch");
        if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_LLSC mismatch");
        if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemRead mismatch");
        if (EX_MemWrite !== ID_MemWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemWrite mismatch");
        if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemByte mismatch");
        if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemHalf mismatch");
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemSignExtend mismatch");
        if (EX_Left !== ID_Left) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Left mismatch");
        if (EX_Right !== ID_Right) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Right mismatch");
        if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_RegWrite mismatch");
        if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemtoReg mismatch");
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReverseEndian mismatch");
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Rs mismatch");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Rt mismatch");
        if (EX_WantRsByEX !== ID_WantRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_WantRsByEX mismatch");
        if (EX_NeedRsByEX !== ID_NeedRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_NeedRsByEX mismatch");
        if (EX_WantRtByEX !== ID_WantRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_WantRtByEX mismatch");
        if (EX_NeedRtByEX !== ID_NeedRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_NeedRtByEX mismatch");
        if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_KernelMode mismatch");
        if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_RestartPC mismatch");
        if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_IsBDS mismatch");
        if (EX_Trap !== ID_Trap) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Trap mismatch");
        if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_TrapCond mismatch");
        if (EX_EX_CanErr !== ID_EX_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_EX_CanErr mismatch");
        if (EX_M_CanErr !== ID_M_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_M_CanErr mismatch");
        if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReadData2 mismatch");
    end
endtask

// Task to check ID_Stall/ID_Flush behavior
task check_id_stall_flush;
    begin
        // Signals that should be cleared
        if (EX_ALUOp !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ALUOp not cleared");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemRead not cleared");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemWrite not cleared");
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_RegWrite not cleared");
        if (EX_Trap !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Trap not cleared");
        if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_EX_CanErr not cleared");
        if (EX_M_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_M_CanErr not cleared");
        if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_WantRsByEX not cleared");
        if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_NeedRsByEX not cleared");
        if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_WantRtByEX not cleared");
        if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_NeedRtByEX not cleared");
        
        // Signals that should still pass through
        if (EX_Link !== ID_Link) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ALUSrcImm mismatch");
        if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Movn mismatch");
        if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Movz mismatch");
        if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_LLSC mismatch");
        if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemByte mismatch");
        if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemHalf mismatch");
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemSignExtend mismatch");
        if (EX_Left !== ID_Left) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Left mismatch");
        if (EX_Right !== ID_Right) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Right mismatch");
        if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemtoReg mismatch");
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReverseEndian mismatch");
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Rs mismatch");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Rt mismatch");
        if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_KernelMode mismatch");
        if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_RestartPC mismatch");
        if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_IsBDS mismatch");
        if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_TrapCond mismatch");
        if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReadData2 mismatch");
    end
endtask

// Task to check EX_Stall behavior
task check_ex_stall;
    begin
        // All outputs should remain unchanged
        if (EX_Link !== ID_Link) $fatal(1, "[REQ_EX_STALL] EX_Link changed");
        if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_EX_STALL] EX_ALUSrcImm changed");
        if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed");
        if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_EX_STALL] EX_Movn changed");
        if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_EX_STALL] EX_Movz changed");
        if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_EX_STALL] EX_LLSC changed");
        if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_EX_STALL] EX_MemRead changed");
        if (EX_MemWrite !== ID_MemWrite) $fatal(1, "[REQ_EX_STALL] EX_MemWrite changed");
        if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_EX_STALL] EX_MemByte changed");
        if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_EX_STALL] EX_MemHalf changed");
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_EX_STALL] EX_MemSignExtend changed");
        if (EX_Left !== ID_Left) $fatal(1, "[REQ_EX_STALL] EX_Left changed");
        if (EX_Right !== ID_Right) $fatal(1, "[REQ_EX_STALL] EX_Right changed");
        if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_EX_STALL] EX_RegWrite changed");
        if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_EX_STALL] EX_MemtoReg changed");
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_EX_STALL] EX_ReverseEndian changed");
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_EX_STALL] EX_Rs changed");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_EX_STALL] EX_Rt changed");
        if (EX_WantRsByEX !== ID_WantRsByEX) $fatal(1, "[REQ_EX_STALL] EX_WantRsByEX changed");
        if (EX_NeedRsByEX !== ID_NeedRsByEX) $fatal(1, "[REQ_EX_STALL] EX_NeedRsByEX changed");
        if (EX_WantRtByEX !== ID_WantRtByEX) $fatal(1, "[REQ_EX_STALL] EX_WantRtByEX changed");
        if (EX_NeedRtByEX !== ID_NeedRtByEX) $fatal(1, "[REQ_EX_STALL] EX_NeedRtByEX changed");
        if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_EX_STALL] EX_KernelMode changed");
        if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_EX_STALL] EX_RestartPC changed");
        if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_EX_STALL] EX_IsBDS changed");
        if (EX_Trap !== ID_Trap) $fatal(1, "[REQ_EX_STALL] EX_Trap changed");
        if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_EX_STALL] EX_TrapCond changed");
        if (EX_EX_CanErr !== ID_EX_CanErr) $fatal(1, "[REQ_EX_STALL] EX_EX_CanErr changed");
        if (EX_M_CanErr !== ID_M_CanErr) $fatal(1, "[REQ_EX_STALL] EX_M_CanErr changed");
        if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed");
        if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_EX_STALL] EX_ReadData2 changed");
    end
endtask

// Main test sequence
initial begin
    // Initialize all inputs
    set_inputs_zero();
    ID_Flush = 0;
    ID_Stall = 0;
    EX_Stall = 0;
    
    // Test 1: Reset active [REQ_RESET]
    apply_reset();
    @(negedge clock);
    check_all_zero();
    $display("Test reset_active passed");
    
    // Test 2: Reset with stall [REQ_RESET]
    set_inputs_nonzero();
    EX_Stall = 1;
    ID_Stall = 1;
    ID_Flush = 1;
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    check_all_zero();
    reset = 0;
    EX_Stall = 0;
    ID_Stall = 0;
    ID_Flush = 0;
    $display("Test reset_with_stall passed");
    
    // Test 3: Reset with flush [REQ_RESET]
    set_inputs_nonzero();
    ID_Flush = 1;
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    check_all_zero();
    reset = 0;
    ID_Flush = 0;
    $display("Test reset_with_flush passed");
    
    // Test 4: Normal operation [REQ_NORMAL_PASS_THROUGH]
    set_inputs_nonzero();
    @(negedge clock);
    @(negedge clock);
    check_normal_pass();
    $display("Test normal_operation passed");
    
    // Test 5: Normal with data [REQ_NORMAL_PASS_THROUGH]
    set_inputs_nonzero();
    ID_ReadData1 = 32'h11111111;
    ID_ReadData2 = 32'h22222222;
    ID_RestartPC = 32'h33333333;
    @(negedge clock);
    @(negedge clock);
    check_normal_pass();
    $display("Test normal_with_data passed");
    
    // Test 6: Normal with control [REQ_NORMAL_PASS_THROUGH]
    set_inputs_nonzero();
    ID_ALUOp = 5'b11111;
    ID_Link = 1;
    ID_RegDst = 1;
    @(negedge clock);
    @(negedge clock);
    check_normal_pass();
    $display("Test normal_with_control passed");
    
    // Test 7: EX_Stall active [REQ_EX_STALL]
    set_inputs_nonzero();
    @(negedge clock); // Load initial values
    set_inputs_zero();
    EX_Stall = 1;
    @(negedge clock);
    @(negedge clock);
    // Check that outputs still hold previous values
    if (EX_ALUOp !== 5'b10101) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during stall");
    if (EX_ReadData1 !== 32'h12345678) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during stall");
    if (EX_ReadData2 !== 32'h9ABCDEF0) $fatal(1, "[REQ_EX_STALL] EX_ReadData2 changed during stall");
    if (EX_RestartPC !== 32'hDEADBEEF) $fatal(1, "[REQ_EX_STALL] EX_RestartPC changed during stall");
    EX_Stall = 0;
    $display("Test ex_stall_active passed");
    
    // Test 8: EX_Stall with ID_Stall [REQ_EX_STALL]
    set_inputs_nonzero();
    @(negedge clock);
    set_inputs_zero();
    EX_Stall = 1;
    ID_Stall = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_ALUOp !== 5'b10101) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during EX+ID stall");
    if (EX_ReadData1 !== 32'h12345678) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during EX+ID stall");
    EX_Stall = 0;
    ID_Stall = 0;
    $display("Test ex_stall_with_id_stall passed");
    
    // Test 9: EX_Stall with flush [REQ_EX_STALL]
    set_inputs_nonzero();
    @(negedge clock);
    set_inputs_zero();
    EX_Stall = 1;
    ID_Flush = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_ALUOp !== 5'b10101) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during EX stall with flush");
    if (EX_ReadData1 !== 32'h12345678) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during EX stall with flush");
    EX_Stall = 0;
    ID_Flush = 0;
    $display("Test ex_stall_with_flush passed");
    
    // Test 10: Stall with changed operand [REQ_EX_STALL]
    set_inputs_nonzero();
    @(negedge clock);
    EX_Stall = 1;
    ID_ReadData1 = 32'hAAAAAAAA;
    ID_ReadData2 = 32'hBBBBBBBB;
    @(negedge clock);
    @(negedge clock);
    if (EX_ReadData1 !== 32'h12345678) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed with new operand during stall");
    if (EX_ReadData2 !== 32'h9ABCDEF0) $fatal(1, "[REQ_EX_STALL] EX_ReadData2 changed with new operand during stall");
    EX_Stall = 0;
    $display("Test stall_with_changed_operand passed");
    
    // Test 11: ID_Stall active [REQ_ID_STALL_OR_FLUSH]
    set_inputs_nonzero();
    ID_Stall = 1;
    @(negedge clock);
    @(negedge clock);
    check_id_stall_flush();
    ID_Stall = 0;
    $display("Test id_stall_active passed");
    
    // Test 12: ID_Flush active [REQ_ID_STALL_OR_FLUSH]
    set_inputs_nonzero();
    ID_Flush = 1;
    @(negedge clock);
    @(negedge clock);
    check_id_stall_flush();
    ID_Flush = 0;
    $display("Test id_flush_active passed");
    
    // Test 13: ID_Stall with ALUOp [REQ_ID_STALL_OR_FLUSH]
    set_inputs_nonzero();
    ID_ALUOp = 5'b01010;
    ID_Stall = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_ALUOp !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ALUOp not cleared during ID stall");
    ID_Stall = 0;
    $display("Test id_stall_with_aluop passed");
    
    // Test 14: ID_Flush with MemRead [REQ_ID_STALL_OR_FLUSH]
    set_inputs_nonzero();
    ID_MemRead = 1;
    ID_Flush = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemRead not cleared during ID flush");
    ID_Flush = 0;
    $display("Test id_flush_with_memread passed");
    
    // Test 15: Stall with register write [REQ_ID_STALL_OR_FLUSH]
    set_inputs_nonzero();
    ID_RegWrite = 1;
    ID_Stall = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_RegWrite not cleared during ID stall");
    ID_Stall = 0;
    $display("Test stall_with_register_write passed");
    
    // Test 16: Flush with memory write [REQ_ID_STALL_OR_FLUSH]
    set_inputs_nonzero();
    ID_MemWrite = 1;
    ID_Flush = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemWrite not cleared during ID flush");
    ID_Flush = 0;
    $display("Test flush_with_memory_write passed");
    
    // Test 17: Positive immediate [REQ_SIGN_EXTEND_IMMEDIATE]
    set_inputs_zero();
    ID_SignExtImm = 17'h00000;
    @(negedge clock);
    @(negedge clock);
    if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Positive immediate sign extension failed");
    $display("Test positive_immediate passed");
    
    // Test 18: Negative immediate [REQ_SIGN_EXTEND_IMMEDIATE]
    set_inputs_zero();
    ID_SignExtImm = 17'h1FFFF;
    @(negedge clock);
    @(negedge clock);
    if (EX_SignExtImm !== 32'hFFFFFFFF) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Negative immediate sign extension failed");
    $display("Test negative_immediate passed");
    
    // Test 19: Zero immediate [REQ_SIGN_EXTEND_IMMEDIATE]
    set_inputs_zero();
    ID_SignExtImm = 17'h00000;
    @(negedge clock);
    @(negedge clock);
    if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Zero immediate sign extension failed");
    $display("Test zero_immediate passed");
    
    // Test 20: Link operation [REQ_LINK_REG_DST]
    set_inputs_zero();
    ID_Link = 1;
    ID_RegDst = 0;
    @(negedge clock);
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b10) $fatal(1, "[REQ_LINK_REG_DST] Link operation encoding failed");
    $display("Test link_operation passed");
    
    // Test 21: Rd destination [REQ_LINK_REG_DST]
    set_inputs_zero();
    ID_Link = 0;
    ID_RegDst = 1;
    @(negedge clock);
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b01) $fatal(1, "[REQ_LINK_REG_DST] Rd destination encoding failed");
    $display("Test rd_destination passed");
    
    // Test 22: Rt destination [REQ_LINK_REG_DST]
    set_inputs_zero();
    ID_Link = 0;
    ID_RegDst = 0;
    @(negedge clock);
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_LINK_REG_DST] Rt destination encoding failed");
    $display("Test rt_destination passed");
    
    // Test 23: Rd field nonzero [REQ_EXTRACT_FIELDS]
    set_inputs_zero();
    ID_SignExtImm = 17'h0F800; // bits [15:11] = 11111
    @(negedge clock);
    @(negedge clock);
    if (EX_Rd !== 5'b11111) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd extraction failed");
    $display("Test rd_field_nonzero passed");
    
    // Test 24: Shamt field nonzero [REQ_EXTRACT_FIELDS]
    set_inputs_zero();
    ID_SignExtImm = 17'h007C0; // bits [10:6] = 11111
    @(negedge clock);
    @(negedge clock);
    if (EX_Shamt !== 5'b11111) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt extraction failed");
    $display("Test shamt_field_nonzero passed");
    
    // Test 25: Both fields zero [REQ_EXTRACT_FIELDS]
    set_inputs_zero();
    ID_SignExtImm = 17'h00000;
    @(negedge clock);
    @(negedge clock);
    if (EX_Rd !== 0) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd not zero");
    if (EX_Shamt !== 0) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt not zero");
    $display("Test both_fields_zero passed");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule

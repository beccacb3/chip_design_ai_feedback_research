`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset = 1;
  reg ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link = 0, ID_RegDst = 0, ID_ALUSrcImm = 0;
  reg [4:0] ID_ALUOp = 0;
  reg ID_Movn = 0, ID_Movz = 0, ID_LLSC = 0, ID_MemRead = 0, ID_MemWrite = 0;
  reg ID_MemByte = 0, ID_MemHalf = 0, ID_MemSignExtend = 0, ID_Left = 0, ID_Right = 0;
  reg ID_RegWrite = 0, ID_MemtoReg = 0, ID_ReverseEndian = 0;
  reg [4:0] ID_Rs = 0, ID_Rt = 0;
  reg ID_WantRsByEX = 0, ID_NeedRsByEX = 0, ID_WantRtByEX = 0, ID_NeedRtByEX = 0, ID_KernelMode = 0;
  reg [31:0] ID_RestartPC = 0;
  reg ID_IsBDS = 0, ID_Trap = 0, ID_TrapCond = 0, ID_EX_CanErr = 0, ID_M_CanErr = 0;
  reg [31:0] ID_ReadData1 = 0, ID_ReadData2 = 0;
  reg [16:0] ID_SignExtImm = 0;

  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
  wire EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite;
  wire EX_MemtoReg, EX_ReverseEndian, EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX;
  wire EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage dut(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
    .ID_Link(ID_Link),.ID_RegDst(ID_RegDst),.ID_ALUSrcImm(ID_ALUSrcImm),.ID_ALUOp(ID_ALUOp),
    .ID_Movn(ID_Movn),.ID_Movz(ID_Movz),.ID_LLSC(ID_LLSC),.ID_MemRead(ID_MemRead),.ID_MemWrite(ID_MemWrite),
    .ID_MemByte(ID_MemByte),.ID_MemHalf(ID_MemHalf),.ID_MemSignExtend(ID_MemSignExtend),.ID_Left(ID_Left),
    .ID_Right(ID_Right),.ID_RegWrite(ID_RegWrite),.ID_MemtoReg(ID_MemtoReg),.ID_ReverseEndian(ID_ReverseEndian),
    .ID_Rs(ID_Rs),.ID_Rt(ID_Rt),.ID_WantRsByEX(ID_WantRsByEX),.ID_NeedRsByEX(ID_NeedRsByEX),
    .ID_WantRtByEX(ID_WantRtByEX),.ID_NeedRtByEX(ID_NeedRtByEX),.ID_KernelMode(ID_KernelMode),
    .ID_RestartPC(ID_RestartPC),.ID_IsBDS(ID_IsBDS),.ID_Trap(ID_Trap),.ID_TrapCond(ID_TrapCond),
    .ID_EX_CanErr(ID_EX_CanErr),.ID_M_CanErr(ID_M_CanErr),.ID_ReadData1(ID_ReadData1),
    .ID_ReadData2(ID_ReadData2),.ID_SignExtImm(ID_SignExtImm),
    .EX_Link(EX_Link),.EX_LinkRegDst(EX_LinkRegDst),.EX_ALUSrcImm(EX_ALUSrcImm),.EX_ALUOp(EX_ALUOp),
    .EX_Movn(EX_Movn),.EX_Movz(EX_Movz),.EX_LLSC(EX_LLSC),.EX_MemRead(EX_MemRead),.EX_MemWrite(EX_MemWrite),
    .EX_MemByte(EX_MemByte),.EX_MemHalf(EX_MemHalf),.EX_MemSignExtend(EX_MemSignExtend),.EX_Left(EX_Left),
    .EX_Right(EX_Right),.EX_RegWrite(EX_RegWrite),.EX_MemtoReg(EX_MemtoReg),.EX_ReverseEndian(EX_ReverseEndian),
    .EX_Rs(EX_Rs),.EX_Rt(EX_Rt),.EX_WantRsByEX(EX_WantRsByEX),.EX_NeedRsByEX(EX_NeedRsByEX),
    .EX_WantRtByEX(EX_WantRtByEX),.EX_NeedRtByEX(EX_NeedRtByEX),.EX_KernelMode(EX_KernelMode),
    .EX_RestartPC(EX_RestartPC),.EX_IsBDS(EX_IsBDS),.EX_Trap(EX_Trap),.EX_TrapCond(EX_TrapCond),
    .EX_EX_CanErr(EX_EX_CanErr),.EX_M_CanErr(EX_M_CanErr),.EX_ReadData1(EX_ReadData1),
    .EX_ReadData2(EX_ReadData2),.EX_SignExtImm(EX_SignExtImm),.EX_Rd(EX_Rd),.EX_Shamt(EX_Shamt));

  always #5 clock = ~clock;

  task drive_ones;
    begin
      ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_ALUOp=5'h1F; ID_Movn=1; ID_Movz=1;
      ID_LLSC=1; ID_MemRead=1; ID_MemWrite=1; ID_MemByte=1; ID_MemHalf=1;
      ID_MemSignExtend=1; ID_Left=1; ID_Right=1; ID_RegWrite=1; ID_MemtoReg=1;
      ID_ReverseEndian=1; ID_Rs=5'h15; ID_Rt=5'h0A; ID_WantRsByEX=1; ID_NeedRsByEX=1;
      ID_WantRtByEX=1; ID_NeedRtByEX=1; ID_KernelMode=1; ID_RestartPC=32'hDEADBEEF;
      ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_ReadData1=32'h12345678; ID_ReadData2=32'h9ABCDEF0; ID_SignExtImm=17'h1ABCD;
    end
  endtask

  task check_zero;
    begin
      if ({EX_Link,EX_ALUSrcImm,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,EX_MemWrite,EX_MemByte,
           EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,EX_MemtoReg,EX_ReverseEndian,
           EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,EX_NeedRtByEX,EX_KernelMode,EX_IsBDS,
           EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr} !== 25'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] control bits not zero"); end
      if (EX_ALUOp !== 0 || EX_Rs !== 0 || EX_Rt !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] ALUOp/Rs/Rt not zero"); end
      if (EX_RestartPC !== 0 || EX_ReadData1 !== 0 || EX_ReadData2 !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] data/PC not zero"); end
      if (EX_LinkRegDst !== 0 || EX_SignExtImm !== 0 || EX_Rd !== 0 || EX_Shamt !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] derived outputs not zero"); end
    end
  endtask

  task load_data;
    begin
      @(negedge clock);
      reset=0; ID_Flush=0; ID_Stall=0; EX_Stall=0;
      drive_ones;
      @(negedge clock);
      if (EX_RestartPC !== 32'hDEADBEEF || EX_ReadData1 !== 32'h12345678)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] setup load failed"); end
    end
  endtask

  task do_reset(input f, input is, input es);
    begin
      load_data;
      ID_Flush=f; ID_Stall=is; EX_Stall=es; reset=1;
      @(negedge clock);
      check_zero;
      @(negedge clock);
      check_zero;
    end
  endtask

  initial begin
    @(negedge clock);
    @(negedge clock);
    check_zero;
    do_reset(0,0,0);
    do_reset(0,1,0);
    do_reset(0,0,1);
    do_reset(0,1,1);
    do_reset(1,0,0);
    do_reset(1,1,1);
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_EX_STALL =====
module tb_REQ_EX_STALL;
    reg __req_done = 1'b0;
  reg clock = 0, reset = 0, ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm;
  reg [4:0] ID_ALUOp;
  reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
      ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  reg [4:0] ID_Rs, ID_Rt;
  reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode;
  reg [31:0] ID_RestartPC, ID_ReadData1, ID_ReadData2;
  reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [16:0] ID_SignExtImm;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite,
       EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite,
       EX_MemtoReg, EX_ReverseEndian, EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX,
       EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage dut(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
    .ID_Link(ID_Link),.ID_RegDst(ID_RegDst),.ID_ALUSrcImm(ID_ALUSrcImm),.ID_ALUOp(ID_ALUOp),
    .ID_Movn(ID_Movn),.ID_Movz(ID_Movz),.ID_LLSC(ID_LLSC),.ID_MemRead(ID_MemRead),.ID_MemWrite(ID_MemWrite),
    .ID_MemByte(ID_MemByte),.ID_MemHalf(ID_MemHalf),.ID_MemSignExtend(ID_MemSignExtend),.ID_Left(ID_Left),
    .ID_Right(ID_Right),.ID_RegWrite(ID_RegWrite),.ID_MemtoReg(ID_MemtoReg),.ID_ReverseEndian(ID_ReverseEndian),
    .ID_Rs(ID_Rs),.ID_Rt(ID_Rt),.ID_WantRsByEX(ID_WantRsByEX),.ID_NeedRsByEX(ID_NeedRsByEX),
    .ID_WantRtByEX(ID_WantRtByEX),.ID_NeedRtByEX(ID_NeedRtByEX),.ID_KernelMode(ID_KernelMode),
    .ID_RestartPC(ID_RestartPC),.ID_IsBDS(ID_IsBDS),.ID_Trap(ID_Trap),.ID_TrapCond(ID_TrapCond),
    .ID_EX_CanErr(ID_EX_CanErr),.ID_M_CanErr(ID_M_CanErr),.ID_ReadData1(ID_ReadData1),
    .ID_ReadData2(ID_ReadData2),.ID_SignExtImm(ID_SignExtImm),
    .EX_Link(EX_Link),.EX_LinkRegDst(EX_LinkRegDst),.EX_ALUSrcImm(EX_ALUSrcImm),.EX_ALUOp(EX_ALUOp),
    .EX_Movn(EX_Movn),.EX_Movz(EX_Movz),.EX_LLSC(EX_LLSC),.EX_MemRead(EX_MemRead),.EX_MemWrite(EX_MemWrite),
    .EX_MemByte(EX_MemByte),.EX_MemHalf(EX_MemHalf),.EX_MemSignExtend(EX_MemSignExtend),.EX_Left(EX_Left),
    .EX_Right(EX_Right),.EX_RegWrite(EX_RegWrite),.EX_MemtoReg(EX_MemtoReg),.EX_ReverseEndian(EX_ReverseEndian),
    .EX_Rs(EX_Rs),.EX_Rt(EX_Rt),.EX_WantRsByEX(EX_WantRsByEX),.EX_NeedRsByEX(EX_NeedRsByEX),
    .EX_WantRtByEX(EX_WantRtByEX),.EX_NeedRtByEX(EX_NeedRtByEX),.EX_KernelMode(EX_KernelMode),
    .EX_RestartPC(EX_RestartPC),.EX_IsBDS(EX_IsBDS),.EX_Trap(EX_Trap),.EX_TrapCond(EX_TrapCond),
    .EX_EX_CanErr(EX_EX_CanErr),.EX_M_CanErr(EX_M_CanErr),.EX_ReadData1(EX_ReadData1),
    .EX_ReadData2(EX_ReadData2),.EX_SignExtImm(EX_SignExtImm),.EX_Rd(EX_Rd),.EX_Shamt(EX_Shamt));

  always #5 clock = ~clock;

  function [255:0] snap(input dummy);
    snap = {EX_Link,EX_LinkRegDst,EX_ALUSrcImm,EX_ALUOp,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,
      EX_MemWrite,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,
      EX_MemtoReg,EX_ReverseEndian,EX_Rs,EX_Rt,EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,
      EX_NeedRtByEX,EX_KernelMode,EX_RestartPC,EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,
      EX_M_CanErr,EX_ReadData1,EX_ReadData2,EX_SignExtImm,EX_Rd,EX_Shamt};
  endfunction

  task randin;
    begin
      ID_Link=$random; ID_RegDst=$random; ID_ALUSrcImm=$random; ID_ALUOp=$random;
      ID_Movn=$random; ID_Movz=$random; ID_LLSC=$random; ID_MemRead=$random;
      ID_MemWrite=$random; ID_MemByte=$random; ID_MemHalf=$random; ID_MemSignExtend=$random;
      ID_Left=$random; ID_Right=$random; ID_RegWrite=$random; ID_MemtoReg=$random;
      ID_ReverseEndian=$random; ID_Rs=$random; ID_Rt=$random; ID_WantRsByEX=$random;
      ID_NeedRsByEX=$random; ID_WantRtByEX=$random; ID_NeedRtByEX=$random;
      ID_KernelMode=$random; ID_RestartPC=$random; ID_IsBDS=$random; ID_Trap=$random;
      ID_TrapCond=$random; ID_EX_CanErr=$random; ID_M_CanErr=$random;
      ID_ReadData1=$random; ID_ReadData2=$random; ID_SignExtImm=$random;
    end
  endtask

  reg [255:0] base;
  integer i, s;

  task stall_case(input st, input fl, input ex);
    begin
      @(negedge clock);
      ID_Stall=0; ID_Flush=0; EX_Stall=0; randin;
      @(negedge clock);
      base = snap(0);
      for (i=0;i<3;i=i+1) begin
        ID_Stall=st; ID_Flush=fl; EX_Stall=ex; randin;
        @(negedge clock);
        if (snap(0) !== base)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] state changed during stall (id_stall=%0d flush=%0d) cycle %0d", st, fl, i); end
      end
      // release: normal clock must load new inputs
      ID_Stall=0; ID_Flush=0; EX_Stall=0; randin;
      @(negedge clock);
      if (EX_ReadData1 !== ID_ReadData1 || EX_RestartPC !== ID_RestartPC)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] pipeline did not advance after stall release"); end
    end
  endtask

  initial begin
    randin;
    reset = 1;
    @(negedge clock); @(negedge clock);
    reset = 0;
    for (s=0; s<4; s=s+1) begin
      stall_case(0,0,1); // ex_stall_active, changed operands
      stall_case(1,0,1); // with ID_Stall
      stall_case(0,1,1); // with flush
      stall_case(1,1,1); // both
    end
    $display("PASS: [REQ_EX_STALL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_NORMAL_PASS_THROUGH =====
module tb_REQ_NORMAL_PASS_THROUGH;
    reg __req_done = 1'b0;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
  reg ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  reg [4:0] ID_ALUOp, ID_Rs, ID_Rt;
  reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode;
  reg [31:0] ID_RestartPC, ID_ReadData1, ID_ReadData2;
  reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [16:0] ID_SignExtImm;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
  wire EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;
  wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;

  IDEX_Stage dut(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
    .ID_Link(ID_Link),.ID_RegDst(ID_RegDst),.ID_ALUSrcImm(ID_ALUSrcImm),.ID_ALUOp(ID_ALUOp),
    .ID_Movn(ID_Movn),.ID_Movz(ID_Movz),.ID_LLSC(ID_LLSC),.ID_MemRead(ID_MemRead),.ID_MemWrite(ID_MemWrite),
    .ID_MemByte(ID_MemByte),.ID_MemHalf(ID_MemHalf),.ID_MemSignExtend(ID_MemSignExtend),.ID_Left(ID_Left),
    .ID_Right(ID_Right),.ID_RegWrite(ID_RegWrite),.ID_MemtoReg(ID_MemtoReg),.ID_ReverseEndian(ID_ReverseEndian),
    .ID_Rs(ID_Rs),.ID_Rt(ID_Rt),.ID_WantRsByEX(ID_WantRsByEX),.ID_NeedRsByEX(ID_NeedRsByEX),
    .ID_WantRtByEX(ID_WantRtByEX),.ID_NeedRtByEX(ID_NeedRtByEX),.ID_KernelMode(ID_KernelMode),
    .ID_RestartPC(ID_RestartPC),.ID_IsBDS(ID_IsBDS),.ID_Trap(ID_Trap),.ID_TrapCond(ID_TrapCond),
    .ID_EX_CanErr(ID_EX_CanErr),.ID_M_CanErr(ID_M_CanErr),.ID_ReadData1(ID_ReadData1),.ID_ReadData2(ID_ReadData2),
    .ID_SignExtImm(ID_SignExtImm),
    .EX_Link(EX_Link),.EX_LinkRegDst(EX_LinkRegDst),.EX_ALUSrcImm(EX_ALUSrcImm),.EX_ALUOp(EX_ALUOp),
    .EX_Movn(EX_Movn),.EX_Movz(EX_Movz),.EX_LLSC(EX_LLSC),.EX_MemRead(EX_MemRead),.EX_MemWrite(EX_MemWrite),
    .EX_MemByte(EX_MemByte),.EX_MemHalf(EX_MemHalf),.EX_MemSignExtend(EX_MemSignExtend),.EX_Left(EX_Left),
    .EX_Right(EX_Right),.EX_RegWrite(EX_RegWrite),.EX_MemtoReg(EX_MemtoReg),.EX_ReverseEndian(EX_ReverseEndian),
    .EX_Rs(EX_Rs),.EX_Rt(EX_Rt),.EX_WantRsByEX(EX_WantRsByEX),.EX_NeedRsByEX(EX_NeedRsByEX),
    .EX_WantRtByEX(EX_WantRtByEX),.EX_NeedRtByEX(EX_NeedRtByEX),.EX_KernelMode(EX_KernelMode),
    .EX_RestartPC(EX_RestartPC),.EX_IsBDS(EX_IsBDS),.EX_Trap(EX_Trap),.EX_TrapCond(EX_TrapCond),
    .EX_EX_CanErr(EX_EX_CanErr),.EX_M_CanErr(EX_M_CanErr),.EX_ReadData1(EX_ReadData1),.EX_ReadData2(EX_ReadData2),
    .EX_SignExtImm(EX_SignExtImm),.EX_Rd(EX_Rd),.EX_Shamt(EX_Shamt));

  always #5 clock=~clock;

  task automatic chk(input [31:0] got, input [31:0] exp, input [127:0] name);
    if (got !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %0s got %h exp %h", name, got, exp); end
  endtask

  task automatic rnd;
    reg [31:0] r;
    begin
      r=$urandom;
      {ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite}=r[7:0];
      {ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian}=r[15:8];
      r=$urandom;
      {ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode,ID_IsBDS,ID_Trap,ID_TrapCond}=r[7:0];
      {ID_EX_CanErr,ID_M_CanErr}=r[9:8];
      ID_ALUOp=r[14:10]; ID_Rs=r[19:15]; ID_Rt=r[24:20];
      ID_RestartPC=$urandom; ID_ReadData1=$urandom; ID_ReadData2=$urandom;
      ID_SignExtImm=$urandom;
    end
  endtask

  task automatic step;
    reg [1:0] elr;
    reg [31:0] se;
    begin
      @(negedge clock); // drive
      rnd;
      @(negedge clock); // posedge in between captured inputs
      chk(EX_Link,ID_Link,"Link"); chk(EX_ALUSrcImm,ID_ALUSrcImm,"ALUSrcImm"); chk(EX_ALUOp,ID_ALUOp,"ALUOp");
      chk(EX_Movn,ID_Movn,"Movn"); chk(EX_Movz,ID_Movz,"Movz"); chk(EX_LLSC,ID_LLSC,"LLSC");
      chk(EX_MemRead,ID_MemRead,"MemRead"); chk(EX_MemWrite,ID_MemWrite,"MemWrite");
      chk(EX_MemByte,ID_MemByte,"MemByte"); chk(EX_MemHalf,ID_MemHalf,"MemHalf");
      chk(EX_MemSignExtend,ID_MemSignExtend,"MemSignExt"); chk(EX_Left,ID_Left,"Left"); chk(EX_Right,ID_Right,"Right");
      chk(EX_RegWrite,ID_RegWrite,"RegWrite"); chk(EX_MemtoReg,ID_MemtoReg,"MemtoReg");
      chk(EX_ReverseEndian,ID_ReverseEndian,"RevEnd"); chk(EX_Rs,ID_Rs,"Rs"); chk(EX_Rt,ID_Rt,"Rt");
      chk(EX_WantRsByEX,ID_WantRsByEX,"WantRs"); chk(EX_NeedRsByEX,ID_NeedRsByEX,"NeedRs");
      chk(EX_WantRtByEX,ID_WantRtByEX,"WantRt"); chk(EX_NeedRtByEX,ID_NeedRtByEX,"NeedRt");
      chk(EX_KernelMode,ID_KernelMode,"Kernel"); chk(EX_RestartPC,ID_RestartPC,"RestartPC");
      chk(EX_IsBDS,ID_IsBDS,"IsBDS"); chk(EX_Trap,ID_Trap,"Trap"); chk(EX_TrapCond,ID_TrapCond,"TrapCond");
      chk(EX_EX_CanErr,ID_EX_CanErr,"EXCanErr"); chk(EX_M_CanErr,ID_M_CanErr,"MCanErr");
      chk(EX_ReadData1,ID_ReadData1,"RD1"); chk(EX_ReadData2,ID_ReadData2,"RD2");
      se={{15{ID_SignExtImm[16]}},ID_SignExtImm};
      chk(EX_SignExtImm,se,"SignExtImm");
      chk(EX_Rd,se[15:11],"Rd"); chk(EX_Shamt,se[10:6],"Shamt");
      elr = ID_Link ? 2'b10 : (ID_RegDst ? 2'b01 : 2'b00);
      chk(EX_LinkRegDst,elr,"LinkRegDst");
    end
  endtask

  integer i;
  initial begin
    rnd;
    reset=1;
    repeat(2) @(negedge clock);
    reset=0;
    for (i=0;i<300;i=i+1) step;
    // directed corners
    @(negedge clock);
    rnd; ID_Link=1; ID_RegDst=1; ID_SignExtImm=17'h1FFFF; ID_ReadData1=32'hFFFFFFFF; ID_ReadData2=0;
    @(negedge clock);
    chk(EX_LinkRegDst,2'b10,"LinkRegDst link");
    chk(EX_SignExtImm,32'hFFFFFFFF,"SignExt neg");
    chk(EX_ReadData1,32'hFFFFFFFF,"RD1 ones");
    ID_Link=0; ID_SignExtImm=17'h0FFFF;
    @(negedge clock);
    chk(EX_LinkRegDst,2'b01,"LinkRegDst rd");
    chk(EX_SignExtImm,32'h0000FFFF,"SignExt pos");
    ID_RegDst=0;
    @(negedge clock);
    chk(EX_LinkRegDst,2'b00,"LinkRegDst rt");
    $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ID_STALL_OR_FLUSH =====
module tb_REQ_ID_STALL_OR_FLUSH;
    reg __req_done = 1'b0;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0;
  reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0;
  reg ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0;
  reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [31:0] ID_ReadData1=0, ID_ReadData2=0;
  reg [16:0] ID_SignExtImm=0;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
  wire EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond;
  wire EX_EX_CanErr, EX_M_CanErr;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage d(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
    .ID_Link(ID_Link),.ID_RegDst(ID_RegDst),.ID_ALUSrcImm(ID_ALUSrcImm),.ID_ALUOp(ID_ALUOp),
    .ID_Movn(ID_Movn),.ID_Movz(ID_Movz),.ID_LLSC(ID_LLSC),.ID_MemRead(ID_MemRead),.ID_MemWrite(ID_MemWrite),
    .ID_MemByte(ID_MemByte),.ID_MemHalf(ID_MemHalf),.ID_MemSignExtend(ID_MemSignExtend),.ID_Left(ID_Left),
    .ID_Right(ID_Right),.ID_RegWrite(ID_RegWrite),.ID_MemtoReg(ID_MemtoReg),.ID_ReverseEndian(ID_ReverseEndian),
    .ID_Rs(ID_Rs),.ID_Rt(ID_Rt),.ID_WantRsByEX(ID_WantRsByEX),.ID_NeedRsByEX(ID_NeedRsByEX),
    .ID_WantRtByEX(ID_WantRtByEX),.ID_NeedRtByEX(ID_NeedRtByEX),.ID_KernelMode(ID_KernelMode),
    .ID_RestartPC(ID_RestartPC),.ID_IsBDS(ID_IsBDS),.ID_Trap(ID_Trap),.ID_TrapCond(ID_TrapCond),
    .ID_EX_CanErr(ID_EX_CanErr),.ID_M_CanErr(ID_M_CanErr),.ID_ReadData1(ID_ReadData1),.ID_ReadData2(ID_ReadData2),
    .ID_SignExtImm(ID_SignExtImm),
    .EX_Link(EX_Link),.EX_LinkRegDst(EX_LinkRegDst),.EX_ALUSrcImm(EX_ALUSrcImm),.EX_ALUOp(EX_ALUOp),
    .EX_Movn(EX_Movn),.EX_Movz(EX_Movz),.EX_LLSC(EX_LLSC),.EX_MemRead(EX_MemRead),.EX_MemWrite(EX_MemWrite),
    .EX_MemByte(EX_MemByte),.EX_MemHalf(EX_MemHalf),.EX_MemSignExtend(EX_MemSignExtend),.EX_Left(EX_Left),
    .EX_Right(EX_Right),.EX_RegWrite(EX_RegWrite),.EX_MemtoReg(EX_MemtoReg),.EX_ReverseEndian(EX_ReverseEndian),
    .EX_Rs(EX_Rs),.EX_Rt(EX_Rt),.EX_WantRsByEX(EX_WantRsByEX),.EX_NeedRsByEX(EX_NeedRsByEX),
    .EX_WantRtByEX(EX_WantRtByEX),.EX_NeedRtByEX(EX_NeedRtByEX),.EX_KernelMode(EX_KernelMode),
    .EX_RestartPC(EX_RestartPC),.EX_IsBDS(EX_IsBDS),.EX_Trap(EX_Trap),.EX_TrapCond(EX_TrapCond),
    .EX_EX_CanErr(EX_EX_CanErr),.EX_M_CanErr(EX_M_CanErr),.EX_ReadData1(EX_ReadData1),.EX_ReadData2(EX_ReadData2),
    .EX_SignExtImm(EX_SignExtImm),.EX_Rd(EX_Rd),.EX_Shamt(EX_Shamt));

  always #5 clock = ~clock;

  task chk(input cond, input [255:0] msg);
    if (!cond) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s", msg); end
  endtask

  task drive_all;
    ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_ALUOp=5'h15; ID_Movn=1; ID_Movz=1; ID_LLSC=1;
    ID_MemRead=1; ID_MemWrite=1; ID_MemByte=1; ID_MemHalf=1; ID_MemSignExtend=1; ID_Left=1; ID_Right=1;
    ID_RegWrite=1; ID_MemtoReg=1; ID_ReverseEndian=1; ID_Rs=5'h0A; ID_Rt=5'h15;
    ID_WantRsByEX=1; ID_NeedRsByEX=1; ID_WantRtByEX=1; ID_NeedRtByEX=1; ID_KernelMode=1;
    ID_RestartPC=32'hDEADBEEC; ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
    ID_ReadData1=32'h12345678; ID_ReadData2=32'h9ABCDEF0; ID_SignExtImm=17'h0ABCD;
  endtask

  // Only signals explicitly named by the spec are checked for clearing
  task check_cleared;
    chk(EX_ALUOp==0,"ALUOp not cleared");
    chk(!EX_MemRead,"MemRead not cleared");
    chk(!EX_MemWrite,"MemWrite not cleared");
    chk(!EX_RegWrite,"RegWrite not cleared");
    chk(!EX_Trap,"Trap not cleared");
    chk(!EX_EX_CanErr,"EX_CanErr not cleared");
    chk(!EX_M_CanErr,"M_CanErr not cleared");
    chk(!EX_WantRsByEX,"WantRs not cleared");
    chk(!EX_NeedRsByEX,"NeedRs not cleared");
    chk(!EX_WantRtByEX,"WantRt not cleared");
    chk(!EX_NeedRtByEX,"NeedRt not cleared");
  endtask

  task check_data;
    chk(EX_Rs==5'h0A,"Rs not captured");
    chk(EX_Rt==5'h15,"Rt not captured");
    chk(EX_RestartPC==32'hDEADBEEC,"RestartPC not captured");
    chk(EX_ReadData1==32'h12345678,"ReadData1 not captured");
    chk(EX_ReadData2==32'h9ABCDEF0,"ReadData2 not captured");
    chk(EX_KernelMode,"KernelMode not captured");
    chk(EX_IsBDS,"IsBDS not captured");
    chk(EX_SignExtImm[16:0]==17'h0ABCD,"SignExtImm not captured");
  endtask

  task run(input st, input fl);
    @(negedge clock);
    drive_all; ID_Stall=st; ID_Flush=fl;
    @(posedge clock); #1;
    check_cleared; check_data;
  endtask

  initial begin
    reset=1; drive_all;
    @(posedge clock); @(negedge clock); reset=0;
    ID_Stall=0; ID_Flush=0;
    @(posedge clock); #1;
    chk(EX_ALUOp==5'h15,"normal ALUOp");
    chk(EX_MemRead && EX_MemWrite && EX_RegWrite && EX_Trap,"normal capture");
    chk(EX_WantRsByEX && EX_NeedRtByEX && EX_EX_CanErr && EX_M_CanErr,"normal capture usage");
    check_data;
    run(1,0);
    run(0,1);
    run(1,1);
    @(negedge clock); ID_Stall=0; ID_Flush=0;
    @(posedge clock); #1;
    chk(EX_ALUOp==5'h15 && EX_MemRead && EX_RegWrite,"no recovery after flush");
    run(1,0);
    run(0,1);
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_EXTEND_IMMEDIATE =====
module tb_REQ_SIGN_EXTEND_IMMEDIATE;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset = 1;
  reg ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg [16:0] imm = 0;
  wire [31:0] ext;
  wire [1:0] lrd;
  wire [4:0] rd, sh;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(ID_Flush), .ID_Stall(ID_Stall), .EX_Stall(EX_Stall),
    .ID_Link(1'b0), .ID_RegDst(1'b0), .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0),
    .ID_Movn(1'b0), .ID_Movz(1'b0), .ID_LLSC(1'b0), .ID_MemRead(1'b0), .ID_MemWrite(1'b0),
    .ID_MemByte(1'b0), .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(imm),
    .EX_Link(), .EX_LinkRegDst(lrd), .EX_ALUSrcImm(), .EX_ALUOp(), .EX_Movn(), .EX_Movz(),
    .EX_LLSC(), .EX_MemRead(), .EX_MemWrite(), .EX_MemByte(), .EX_MemHalf(), .EX_MemSignExtend(),
    .EX_Left(), .EX_Right(), .EX_RegWrite(), .EX_MemtoReg(), .EX_ReverseEndian(),
    .EX_Rs(), .EX_Rt(), .EX_WantRsByEX(), .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(),
    .EX_KernelMode(), .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(), .EX_TrapCond(), .EX_EX_CanErr(),
    .EX_M_CanErr(), .EX_ReadData1(), .EX_ReadData2(),
    .EX_SignExtImm(ext), .EX_Rd(rd), .EX_Shamt(sh));

  always #5 clock = ~clock;

  task check(input [16:0] v);
    reg [31:0] exp;
    begin
      @(negedge clock);
      imm = v;
      @(posedge clock);
      #1;
      exp = {{15{v[16]}}, v};
      if (ext !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] imm=%h got=%h exp=%h", v, ext, exp); end
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(posedge clock);
    @(negedge clock);
    reset = 0;
    // zero
    check(17'h00000);
    // positive
    check(17'h00001);
    check(17'h00005);
    check(17'h0FFFF);
    check(17'h07FFF);
    check(17'h0AAAA);
    // negative
    check(17'h10000);
    check(17'h10001);
    check(17'h1FFFF);
    check(17'h18000);
    check(17'h15555);
    // back to zero after negative
    check(17'h00000);
    for (i = 0; i < 100; i = i + 1)
      check($random);
    $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_LINK_REG_DST =====
module tb_REQ_LINK_REG_DST;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset = 1;
  reg ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link = 0, ID_RegDst = 0;
  wire EX_Link;
  wire [1:0] EX_LinkRegDst;

  IDEX_Stage dut(
    .clock(clock), .reset(reset),
    .ID_Flush(ID_Flush), .ID_Stall(ID_Stall), .EX_Stall(EX_Stall),
    .ID_Link(ID_Link), .ID_RegDst(ID_RegDst),
    .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0), .ID_Movn(1'b0), .ID_Movz(1'b0),
    .ID_LLSC(1'b0), .ID_MemRead(1'b0), .ID_MemWrite(1'b0), .ID_MemByte(1'b0),
    .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(17'd0),
    .EX_Link(EX_Link), .EX_LinkRegDst(EX_LinkRegDst),
    .EX_ALUSrcImm(), .EX_ALUOp(), .EX_Movn(), .EX_Movz(), .EX_LLSC(),
    .EX_MemRead(), .EX_MemWrite(), .EX_MemByte(), .EX_MemHalf(),
    .EX_MemSignExtend(), .EX_Left(), .EX_Right(), .EX_RegWrite(),
    .EX_MemtoReg(), .EX_ReverseEndian(), .EX_Rs(), .EX_Rt(),
    .EX_WantRsByEX(), .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(),
    .EX_KernelMode(), .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(),
    .EX_TrapCond(), .EX_EX_CanErr(), .EX_M_CanErr(), .EX_ReadData1(),
    .EX_ReadData2(), .EX_SignExtImm(), .EX_Rd(), .EX_Shamt());

  always #5 clock = ~clock;

  task automatic apply(input l, input r);
    reg [1:0] exp;
    begin
      @(negedge clock);
      ID_Link = l; ID_RegDst = r;
      @(posedge clock);
      #2;
      if (EX_Link !== l)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link mismatch link=%b", l); end
      exp = l ? 2'b10 : (r ? 2'b01 : 2'b00);
      if (EX_LinkRegDst !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] link=%b regdst=%b got %b exp %b",
               l, r, EX_LinkRegDst, exp); end
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(negedge clock);
    reset = 0;
    apply(0, 0);  // rt destination
    apply(0, 1);  // rd destination
    apply(1, 0);  // link
    apply(1, 1);  // link has priority over rd
    apply(0, 1);
    apply(0, 0);
    for (i = 0; i < 16; i = i + 1) apply(i[0], i[1]);
    $display("PASS: [REQ_LINK_REG_DST]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
module tb_REQ_EXTRACT_FIELDS;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset = 1;
  reg [16:0] imm = 0;
  wire [31:0] sx;
  wire [4:0] rd, sh;
  wire [1:0] lrd;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(1'b0), .ID_Stall(1'b0), .EX_Stall(1'b0),
    .ID_Link(1'b0), .ID_RegDst(1'b0), .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0),
    .ID_Movn(1'b0), .ID_Movz(1'b0), .ID_LLSC(1'b0), .ID_MemRead(1'b0),
    .ID_MemWrite(1'b0), .ID_MemByte(1'b0), .ID_MemHalf(1'b0),
    .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(imm),
    .EX_Link(), .EX_LinkRegDst(lrd), .EX_ALUSrcImm(), .EX_ALUOp(),
    .EX_Movn(), .EX_Movz(), .EX_LLSC(), .EX_MemRead(), .EX_MemWrite(),
    .EX_MemByte(), .EX_MemHalf(), .EX_MemSignExtend(), .EX_Left(),
    .EX_Right(), .EX_RegWrite(), .EX_MemtoReg(), .EX_ReverseEndian(),
    .EX_Rs(), .EX_Rt(), .EX_WantRsByEX(), .EX_NeedRsByEX(),
    .EX_WantRtByEX(), .EX_NeedRtByEX(), .EX_KernelMode(), .EX_RestartPC(),
    .EX_IsBDS(), .EX_Trap(), .EX_TrapCond(), .EX_EX_CanErr(), .EX_M_CanErr(),
    .EX_ReadData1(), .EX_ReadData2(), .EX_SignExtImm(sx),
    .EX_Rd(rd), .EX_Shamt(sh));

  always #5 clock = ~clock;

  task apply(input [16:0] v);
    begin
      imm = v;
      @(posedge clock);
      #2;
      if (rd !== sx[15:11])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd=%h expected %h (imm=%h sx=%h)", rd, sx[15:11], v, sx); end
      if (sh !== sx[10:6])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt=%h expected %h (imm=%h sx=%h)", sh, sx[10:6], v, sx); end
      if (^sx === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_SignExtImm unknown"); end
    end
  endtask

  integer i;
  initial begin
    @(negedge clock);
    @(negedge clock);
    reset = 0;
    @(negedge clock);
    // both zero
    apply(17'h00000);
    apply(17'h0003F);
    apply(17'h10000);
    apply(17'h1003F);
    // rd nonzero only
    apply(17'h00800);
    apply(17'h0F800);
    apply(17'h05000);
    apply(17'h1F83F);
    // shamt nonzero only
    apply(17'h00040);
    apply(17'h007C0);
    apply(17'h00340);
    apply(17'h107C0);
    // both
    apply(17'h0FFC0);
    apply(17'h1FFFF);
    apply(17'h0AAAA);
    apply(17'h15555);
    // random
    for (i = 0; i < 200; i = i + 1)
      apply($random);
    $display("PASS: [REQ_EXTRACT_FIELDS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EX_STALL u_REQ_EX_STALL();
    tb_REQ_NORMAL_PASS_THROUGH u_REQ_NORMAL_PASS_THROUGH();
    tb_REQ_ID_STALL_OR_FLUSH u_REQ_ID_STALL_OR_FLUSH();
    tb_REQ_SIGN_EXTEND_IMMEDIATE u_REQ_SIGN_EXTEND_IMMEDIATE();
    tb_REQ_LINK_REG_DST u_REQ_LINK_REG_DST();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EX_STALL.__req_done && u_REQ_NORMAL_PASS_THROUGH.__req_done && u_REQ_ID_STALL_OR_FLUSH.__req_done && u_REQ_SIGN_EXTEND_IMMEDIATE.__req_done && u_REQ_LINK_REG_DST.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

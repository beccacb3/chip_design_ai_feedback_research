`timescale 1ns/1ps
module tb_REQ_NORMAL_PASS_THROUGH;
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
    if (got !== exp) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %0s got %h exp %h", name, got, exp);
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
    $finish;
  end
endmodule

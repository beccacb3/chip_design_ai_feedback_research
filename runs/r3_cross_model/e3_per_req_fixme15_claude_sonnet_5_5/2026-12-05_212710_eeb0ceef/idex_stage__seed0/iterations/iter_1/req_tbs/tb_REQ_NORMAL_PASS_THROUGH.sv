`timescale 1ns/1ps
module tb_REQ_NORMAL_PASS_THROUGH;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm; reg [4:0] ID_ALUOp;
  reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf, ID_MemSignExtend;
  reg ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  reg [4:0] ID_Rs, ID_Rt;
  reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode;
  reg [31:0] ID_RestartPC;
  reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [31:0] ID_ReadData1, ID_ReadData2; reg [16:0] ID_SignExtImm;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
  wire EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst; wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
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

  reg [31:0] se; reg [1:0] elrd;
  integer i;

  task chk(input [31:0] a, input [31:0] b, input [255:0] n);
    if (a !== b) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %0s got %h exp %h", n, a, b);
  endtask

  task drive(input [255:0] mode);
    begin
      if (mode == 0) begin
        ID_Link=0;ID_RegDst=0;ID_ALUSrcImm=0;ID_ALUOp=0;ID_Movn=0;ID_Movz=0;ID_LLSC=0;ID_MemRead=0;
        ID_MemWrite=0;ID_MemByte=0;ID_MemHalf=0;ID_MemSignExtend=0;ID_Left=0;ID_Right=0;ID_RegWrite=0;
        ID_MemtoReg=0;ID_ReverseEndian=0;ID_Rs=0;ID_Rt=0;ID_WantRsByEX=0;ID_NeedRsByEX=0;ID_WantRtByEX=0;
        ID_NeedRtByEX=0;ID_KernelMode=0;ID_RestartPC=0;ID_IsBDS=0;ID_Trap=0;ID_TrapCond=0;ID_EX_CanErr=0;
        ID_M_CanErr=0;ID_ReadData1=0;ID_ReadData2=0;ID_SignExtImm=0;
      end else if (mode == 1) begin
        ID_Link=1;ID_RegDst=1;ID_ALUSrcImm=1;ID_ALUOp=5'h1f;ID_Movn=1;ID_Movz=1;ID_LLSC=1;ID_MemRead=1;
        ID_MemWrite=1;ID_MemByte=1;ID_MemHalf=1;ID_MemSignExtend=1;ID_Left=1;ID_Right=1;ID_RegWrite=1;
        ID_MemtoReg=1;ID_ReverseEndian=1;ID_Rs=5'h1f;ID_Rt=5'h1f;ID_WantRsByEX=1;ID_NeedRsByEX=1;ID_WantRtByEX=1;
        ID_NeedRtByEX=1;ID_KernelMode=1;ID_RestartPC=32'hffffffff;ID_IsBDS=1;ID_Trap=1;ID_TrapCond=1;ID_EX_CanErr=1;
        ID_M_CanErr=1;ID_ReadData1=32'hffffffff;ID_ReadData2=32'hffffffff;ID_SignExtImm=17'h1ffff;
      end else begin
        ID_Link=$random;ID_RegDst=$random;ID_ALUSrcImm=$random;ID_ALUOp=$random;ID_Movn=$random;ID_Movz=$random;
        ID_LLSC=$random;ID_MemRead=$random;ID_MemWrite=$random;ID_MemByte=$random;ID_MemHalf=$random;
        ID_MemSignExtend=$random;ID_Left=$random;ID_Right=$random;ID_RegWrite=$random;ID_MemtoReg=$random;
        ID_ReverseEndian=$random;ID_Rs=$random;ID_Rt=$random;ID_WantRsByEX=$random;ID_NeedRsByEX=$random;
        ID_WantRtByEX=$random;ID_NeedRtByEX=$random;ID_KernelMode=$random;ID_RestartPC=$random;ID_IsBDS=$random;
        ID_Trap=$random;ID_TrapCond=$random;ID_EX_CanErr=$random;ID_M_CanErr=$random;ID_ReadData1=$random;
        ID_ReadData2=$random;ID_SignExtImm=$random;
      end
    end
  endtask

  task step(input [255:0] mode);
    begin
      @(negedge clock);
      drive(mode);
      @(negedge clock);
      se = {{15{ID_SignExtImm[16]}}, ID_SignExtImm};
      elrd = ID_Link ? 2'b10 : (ID_RegDst ? 2'b01 : 2'b00);
      chk(EX_Link,ID_Link,"Link"); chk(EX_LinkRegDst,elrd,"LinkRegDst");
      chk(EX_ALUSrcImm,ID_ALUSrcImm,"ALUSrcImm"); chk(EX_ALUOp,ID_ALUOp,"ALUOp");
      chk(EX_Movn,ID_Movn,"Movn"); chk(EX_Movz,ID_Movz,"Movz"); chk(EX_LLSC,ID_LLSC,"LLSC");
      chk(EX_MemRead,ID_MemRead,"MemRead"); chk(EX_MemWrite,ID_MemWrite,"MemWrite");
      chk(EX_MemByte,ID_MemByte,"MemByte"); chk(EX_MemHalf,ID_MemHalf,"MemHalf");
      chk(EX_MemSignExtend,ID_MemSignExtend,"MemSignExtend"); chk(EX_Left,ID_Left,"Left");
      chk(EX_Right,ID_Right,"Right"); chk(EX_RegWrite,ID_RegWrite,"RegWrite");
      chk(EX_MemtoReg,ID_MemtoReg,"MemtoReg"); chk(EX_ReverseEndian,ID_ReverseEndian,"ReverseEndian");
      chk(EX_Rs,ID_Rs,"Rs"); chk(EX_Rt,ID_Rt,"Rt");
      chk(EX_WantRsByEX,ID_WantRsByEX,"WantRs"); chk(EX_NeedRsByEX,ID_NeedRsByEX,"NeedRs");
      chk(EX_WantRtByEX,ID_WantRtByEX,"WantRt"); chk(EX_NeedRtByEX,ID_NeedRtByEX,"NeedRt");
      chk(EX_KernelMode,ID_KernelMode,"KernelMode"); chk(EX_RestartPC,ID_RestartPC,"RestartPC");
      chk(EX_IsBDS,ID_IsBDS,"IsBDS"); chk(EX_Trap,ID_Trap,"Trap"); chk(EX_TrapCond,ID_TrapCond,"TrapCond");
      chk(EX_EX_CanErr,ID_EX_CanErr,"EX_CanErr"); chk(EX_M_CanErr,ID_M_CanErr,"M_CanErr");
      chk(EX_ReadData1,ID_ReadData1,"ReadData1"); chk(EX_ReadData2,ID_ReadData2,"ReadData2");
      chk(EX_SignExtImm,se,"SignExtImm");
      chk(EX_Rd,se[15:11],"Rd"); chk(EX_Shamt,se[10:6],"Shamt");
    end
  endtask

  initial begin
    drive(0);
    reset = 1;
    repeat (3) @(negedge clock);
    reset = 0;
    step(0);
    step(1);
    step(0);
    for (i=0;i<200;i=i+1) step(2);
    $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
    $finish;
  end
endmodule

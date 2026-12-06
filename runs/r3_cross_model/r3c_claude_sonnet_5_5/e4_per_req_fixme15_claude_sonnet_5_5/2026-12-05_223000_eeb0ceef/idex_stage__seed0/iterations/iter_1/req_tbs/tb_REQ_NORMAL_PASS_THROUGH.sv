`timescale 1ns/1ps
module tb_REQ_NORMAL_PASS_THROUGH;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite;
  reg ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian;
  reg [4:0] ID_ALUOp,ID_Rs,ID_Rt;
  reg ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode;
  reg [31:0] ID_RestartPC,ID_ReadData1,ID_ReadData2;
  reg ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr;
  reg [16:0] ID_SignExtImm;
  wire EX_Link,EX_ALUSrcImm,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,EX_MemWrite,EX_MemByte,EX_MemHalf;
  wire EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,EX_MemtoReg,EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp,EX_Rs,EX_Rt,EX_Rd,EX_Shamt;
  wire EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,EX_NeedRtByEX,EX_KernelMode;
  wire [31:0] EX_RestartPC,EX_ReadData1,EX_ReadData2,EX_SignExtImm;
  wire EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr;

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

  always #5 clock=~clock;

  integer i, errs=0;
  reg [31:0] r;
  reg [31:0] expimm;
  reg [1:0] explink;

  task chk1(input a, input b, input [255:0] n);
    if (a!==b) $fatal(1,"FAIL: [REQ_NORMAL_PASS_THROUGH] mismatch %0s got %b exp %b",n,a,b);
  endtask
  task chkv(input [31:0] a, input [31:0] b, input [255:0] n);
    if (a!==b) $fatal(1,"FAIL: [REQ_NORMAL_PASS_THROUGH] mismatch %0s got %h exp %h",n,a,b);
  endtask

  task randomize_in(input integer mode);
    begin
      if (mode==0) begin r=32'h0; end
      else if (mode==1) begin r=32'hFFFFFFFF; end
      else r=$random;
      {ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite}=(mode==0)?8'h0:(mode==1)?8'hFF:$random;
      {ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian}=(mode==0)?8'h0:(mode==1)?8'hFF:$random;
      {ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode}=(mode==0)?5'h0:(mode==1)?5'h1F:$random;
      {ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr}=(mode==0)?5'h0:(mode==1)?5'h1F:$random;
      ID_ALUOp=(mode==0)?0:(mode==1)?5'h1F:$random;
      ID_Rs=(mode==0)?0:(mode==1)?5'h1F:$random;
      ID_Rt=(mode==0)?0:(mode==1)?5'h1F:$random;
      ID_RestartPC=(mode==0)?0:(mode==1)?32'hFFFFFFFF:$random;
      ID_ReadData1=(mode==0)?0:(mode==1)?32'hFFFFFFFF:$random;
      ID_ReadData2=(mode==0)?0:(mode==1)?32'hFFFFFFFF:$random;
      ID_SignExtImm=(mode==0)?17'h0:(mode==1)?17'h1FFFF:$random;
    end
  endtask

  task cycle_check;
    begin
      @(negedge clock);
      // inputs already applied before this negedge; capture at next posedge
      @(posedge clock);
      #2;
      chk1(EX_Link,ID_Link,"Link"); chk1(EX_ALUSrcImm,ID_ALUSrcImm,"ALUSrcImm");
      chkv(EX_ALUOp,ID_ALUOp,"ALUOp"); chk1(EX_Movn,ID_Movn,"Movn"); chk1(EX_Movz,ID_Movz,"Movz");
      chk1(EX_LLSC,ID_LLSC,"LLSC"); chk1(EX_MemRead,ID_MemRead,"MemRead"); chk1(EX_MemWrite,ID_MemWrite,"MemWrite");
      chk1(EX_MemByte,ID_MemByte,"MemByte"); chk1(EX_MemHalf,ID_MemHalf,"MemHalf");
      chk1(EX_MemSignExtend,ID_MemSignExtend,"MemSignExtend"); chk1(EX_Left,ID_Left,"Left");
      chk1(EX_Right,ID_Right,"Right"); chk1(EX_RegWrite,ID_RegWrite,"RegWrite");
      chk1(EX_MemtoReg,ID_MemtoReg,"MemtoReg"); chk1(EX_ReverseEndian,ID_ReverseEndian,"ReverseEndian");
      chkv(EX_Rs,ID_Rs,"Rs"); chkv(EX_Rt,ID_Rt,"Rt");
      chk1(EX_WantRsByEX,ID_WantRsByEX,"WantRs"); chk1(EX_NeedRsByEX,ID_NeedRsByEX,"NeedRs");
      chk1(EX_WantRtByEX,ID_WantRtByEX,"WantRt"); chk1(EX_NeedRtByEX,ID_NeedRtByEX,"NeedRt");
      chk1(EX_KernelMode,ID_KernelMode,"KernelMode");
      chkv(EX_RestartPC,ID_RestartPC,"RestartPC");
      chk1(EX_IsBDS,ID_IsBDS,"IsBDS"); chk1(EX_Trap,ID_Trap,"Trap"); chk1(EX_TrapCond,ID_TrapCond,"TrapCond");
      chk1(EX_EX_CanErr,ID_EX_CanErr,"EX_CanErr"); chk1(EX_M_CanErr,ID_M_CanErr,"M_CanErr");
      chkv(EX_ReadData1,ID_ReadData1,"ReadData1"); chkv(EX_ReadData2,ID_ReadData2,"ReadData2");
      expimm={{15{ID_SignExtImm[16]}},ID_SignExtImm};
      chkv(EX_SignExtImm,expimm,"SignExtImm");
      chkv(EX_Rd,expimm[15:11],"Rd"); chkv(EX_Shamt,expimm[10:6],"Shamt");
      explink=ID_Link?2'b10:(ID_RegDst?2'b01:2'b00);
      chkv(EX_LinkRegDst,explink,"LinkRegDst");
    end
  endtask

  initial begin
    randomize_in(0);
    reset=1;
    @(negedge clock); @(negedge clock);
    reset=0;
    // directed
    randomize_in(1); cycle_check;
    randomize_in(0); cycle_check;
    randomize_in(1); cycle_check;
    // link/regdst combos
    for (i=0;i<4;i=i+1) begin
      randomize_in(2); ID_Link=i[0]; ID_RegDst=i[1]; cycle_check;
    end
    // sign ext boundaries
    randomize_in(2); ID_SignExtImm=17'h0FFFF; cycle_check;
    randomize_in(2); ID_SignExtImm=17'h10000; cycle_check;
    // random
    for (i=0;i<300;i=i+1) begin
      randomize_in(2); cycle_check;
    end
    $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
    $finish;
  end
endmodule

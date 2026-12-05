module tb;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite,ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian;
  reg [4:0] ID_ALUOp,ID_Rs,ID_Rt;
  reg ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode,ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr;
  reg [31:0] ID_RestartPC,ID_ReadData1,ID_ReadData2;
  reg [16:0] ID_SignExtImm;
  wire EX_Link,EX_ALUSrcImm,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,EX_MemWrite,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,EX_MemtoReg,EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp,EX_Rs,EX_Rt,EX_Rd,EX_Shamt;
  wire EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,EX_NeedRtByEX,EX_KernelMode,EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr;
  wire [31:0] EX_RestartPC,EX_ReadData1,EX_ReadData2,EX_SignExtImm;

  IDEX_Stage d(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
   .ID_Link(ID_Link),.ID_RegDst(ID_RegDst),.ID_ALUSrcImm(ID_ALUSrcImm),.ID_ALUOp(ID_ALUOp),.ID_Movn(ID_Movn),.ID_Movz(ID_Movz),.ID_LLSC(ID_LLSC),
   .ID_MemRead(ID_MemRead),.ID_MemWrite(ID_MemWrite),.ID_MemByte(ID_MemByte),.ID_MemHalf(ID_MemHalf),.ID_MemSignExtend(ID_MemSignExtend),
   .ID_Left(ID_Left),.ID_Right(ID_Right),.ID_RegWrite(ID_RegWrite),.ID_MemtoReg(ID_MemtoReg),.ID_ReverseEndian(ID_ReverseEndian),
   .ID_Rs(ID_Rs),.ID_Rt(ID_Rt),.ID_WantRsByEX(ID_WantRsByEX),.ID_NeedRsByEX(ID_NeedRsByEX),.ID_WantRtByEX(ID_WantRtByEX),.ID_NeedRtByEX(ID_NeedRtByEX),
   .ID_KernelMode(ID_KernelMode),.ID_RestartPC(ID_RestartPC),.ID_IsBDS(ID_IsBDS),.ID_Trap(ID_Trap),.ID_TrapCond(ID_TrapCond),
   .ID_EX_CanErr(ID_EX_CanErr),.ID_M_CanErr(ID_M_CanErr),.ID_ReadData1(ID_ReadData1),.ID_ReadData2(ID_ReadData2),.ID_SignExtImm(ID_SignExtImm),
   .EX_Link(EX_Link),.EX_LinkRegDst(EX_LinkRegDst),.EX_ALUSrcImm(EX_ALUSrcImm),.EX_ALUOp(EX_ALUOp),.EX_Movn(EX_Movn),.EX_Movz(EX_Movz),.EX_LLSC(EX_LLSC),
   .EX_MemRead(EX_MemRead),.EX_MemWrite(EX_MemWrite),.EX_MemByte(EX_MemByte),.EX_MemHalf(EX_MemHalf),.EX_MemSignExtend(EX_MemSignExtend),
   .EX_Left(EX_Left),.EX_Right(EX_Right),.EX_RegWrite(EX_RegWrite),.EX_MemtoReg(EX_MemtoReg),.EX_ReverseEndian(EX_ReverseEndian),
   .EX_Rs(EX_Rs),.EX_Rt(EX_Rt),.EX_WantRsByEX(EX_WantRsByEX),.EX_NeedRsByEX(EX_NeedRsByEX),.EX_WantRtByEX(EX_WantRtByEX),.EX_NeedRtByEX(EX_NeedRtByEX),
   .EX_KernelMode(EX_KernelMode),.EX_RestartPC(EX_RestartPC),.EX_IsBDS(EX_IsBDS),.EX_Trap(EX_Trap),.EX_TrapCond(EX_TrapCond),
   .EX_EX_CanErr(EX_EX_CanErr),.EX_M_CanErr(EX_M_CanErr),.EX_ReadData1(EX_ReadData1),.EX_ReadData2(EX_ReadData2),
   .EX_SignExtImm(EX_SignExtImm),.EX_Rd(EX_Rd),.EX_Shamt(EX_Shamt));

  // expected state
  reg e_Link,e_RegDst,e_ALUSrcImm,e_Movn,e_Movz,e_LLSC,e_MemRead,e_MemWrite,e_MemByte,e_MemHalf,e_MemSE,e_Left,e_Right,e_RegWrite,e_MemtoReg,e_RevEnd;
  reg [4:0] e_ALUOp,e_Rs,e_Rt;
  reg e_WRs,e_NRs,e_WRt,e_NRt,e_Kern,e_BDS,e_Trap,e_TrapC,e_EXCE,e_MCE;
  reg [31:0] e_PC,e_D1,e_D2; reg [16:0] e_Imm;
  reg [31:0] ext; reg [1:0] elrd;
  integer i;

  task fail(input [255:0] m); begin $fatal(1,"FAIL: %0s",m); end endtask

  task chk(input [255:0] tag);
    begin
      ext={{15{e_Imm[16]}},e_Imm};
      elrd={e_Link,(~e_Link)&e_RegDst};
      if(EX_Link!==e_Link||EX_ALUSrcImm!==e_ALUSrcImm||EX_Rs!==e_Rs||EX_Rt!==e_Rt||EX_RestartPC!==e_PC||EX_ReadData1!==e_D1||EX_ReadData2!==e_D2)
        $fatal(1,"FAIL: [%0s] data/control mismatch",tag);
      if(EX_ALUOp!==e_ALUOp||EX_Movn!==e_Movn||EX_Movz!==e_Movz||EX_LLSC!==e_LLSC||EX_MemRead!==e_MemRead||EX_MemWrite!==e_MemWrite||EX_RegWrite!==e_RegWrite)
        $fatal(1,"FAIL: [%0s] cleared-group mismatch",tag);
      if(EX_Trap!==e_Trap||EX_EX_CanErr!==e_EXCE||EX_M_CanErr!==e_MCE||EX_WantRsByEX!==e_WRs||EX_NeedRsByEX!==e_NRs||EX_WantRtByEX!==e_WRt||EX_NeedRtByEX!==e_NRt)
        $fatal(1,"FAIL: [%0s] trap/err/use mismatch",tag);
      if(EX_SignExtImm!==ext) $fatal(1,"FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] [%0s] ext",tag);
      if(EX_LinkRegDst!==elrd) $fatal(1,"FAIL: [REQ_LINK_REG_DST] [%0s] lrd",tag);
      if(EX_Rd!==ext[15:11]||EX_Shamt!==ext[10:6]) $fatal(1,"FAIL: [REQ_EXTRACT_FIELDS] [%0s] fields",tag);
    end
  endtask

  task clr_all; begin
    e_Link=0;e_RegDst=0;e_ALUSrcImm=0;e_Movn=0;e_Movz=0;e_LLSC=0;e_MemRead=0;e_MemWrite=0;e_MemByte=0;e_MemHalf=0;e_MemSE=0;e_Left=0;e_Right=0;e_RegWrite=0;e_MemtoReg=0;e_RevEnd=0;
    e_ALUOp=0;e_Rs=0;e_Rt=0;e_WRs=0;e_NRs=0;e_WRt=0;e_NRt=0;e_Kern=0;e_BDS=0;e_Trap=0;e_TrapC=0;e_EXCE=0;e_MCE=0;e_PC=0;e_D1=0;e_D2=0;e_Imm=0;
  end endtask

  task rnd; begin
    {ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite,ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian}=$random;
    ID_ALUOp=$random;ID_Rs=$random;ID_Rt=$random;
    {ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode,ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr}=$random;
    ID_RestartPC=$random;ID_ReadData1=$random;ID_ReadData2=$random;ID_SignExtImm=$random;
  end endtask

  // one cycle: apply controls, clock, update model, check
  task cyc(input r,input fl,input ist,input es,input [255:0] tag);
    begin
      @(negedge clock);
      reset=r;ID_Flush=fl;ID_Stall=ist;EX_Stall=es;
      @(posedge clock); #1;
      if(r) clr_all;
      else if(!es) begin
        e_Link=ID_Link;e_RegDst=ID_RegDst;e_ALUSrcImm=ID_ALUSrcImm;e_Rs=ID_Rs;e_Rt=ID_Rt;e_PC=ID_RestartPC;e_D1=ID_ReadData1;e_D2=ID_ReadData2;e_Imm=ID_SignExtImm;
        if(ist||fl) begin
          e_ALUOp=0;e_Movn=0;e_Movz=0;e_LLSC=0;e_MemRead=0;e_MemWrite=0;e_RegWrite=0;e_Trap=0;e_EXCE=0;e_MCE=0;e_WRs=0;e_NRs=0;e_WRt=0;e_NRt=0;
        end else begin
          e_ALUOp=ID_ALUOp;e_Movn=ID_Movn;e_Movz=ID_Movz;e_LLSC=ID_LLSC;e_MemRead=ID_MemRead;e_MemWrite=ID_MemWrite;e_RegWrite=ID_RegWrite;
          e_Trap=ID_Trap;e_EXCE=ID_EX_CanErr;e_MCE=ID_M_CanErr;e_WRs=ID_WantRsByEX;e_NRs=ID_NeedRsByEX;e_WRt=ID_WantRtByEX;e_NRt=ID_NeedRtByEX;
        end
      end
      chk(tag);
    end
  endtask

  always #5 clock=~clock;

  initial begin
    clr_all; rnd;
    cyc(1,0,0,0,"[REQ_RESET] reset");
    rnd; cyc(1,1,1,1,"[REQ_RESET] reset w/ all");
    // normal
    for(i=0;i<20;i=i+1) begin rnd; cyc(0,0,0,0,"[REQ_NORMAL_PASS_THROUGH]"); end
    // all-ones control
    ID_Link=1;ID_RegDst=1;ID_ALUOp=5'h1f;ID_MemRead=1;ID_MemWrite=1;ID_RegWrite=1;ID_Trap=1;ID_EX_CanErr=1;ID_M_CanErr=1;
    ID_WantRsByEX=1;ID_NeedRsByEX=1;ID_WantRtByEX=1;ID_NeedRtByEX=1;ID_Movn=1;ID_Movz=1;ID_LLSC=1;
    cyc(0,0,0,0,"[REQ_NORMAL_PASS_THROUGH] ones");
    // immediates and link dst
    ID_SignExtImm=17'h0; cyc(0,0,0,0,"[REQ_SIGN_EXTEND_IMMEDIATE] zero");
    ID_SignExtImm=17'h0ffff; cyc(0,0,0,0,"[REQ_SIGN_EXTEND_IMMEDIATE] pos");
    ID_SignExtImm=17'h10000; cyc(0,0,0,0,"[REQ_SIGN_EXTEND_IMMEDIATE] neg");
    ID_SignExtImm=17'h1ffff; cyc(0,0,0,0,"[REQ_SIGN_EXTEND_IMMEDIATE] neg ones");
    ID_SignExtImm=17'h0f800; cyc(0,0,0,0,"[REQ_EXTRACT_FIELDS] rd");
    ID_SignExtImm=17'h007c0; cyc(0,0,0,0,"[REQ_EXTRACT_FIELDS] shamt");
    ID_SignExtImm=17'h0003f; cyc(0,0,0,0,"[REQ_EXTRACT_FIELDS] zero fields");
    for(i=0;i<4;i=i+1) begin ID_Link=i[1];ID_RegDst=i[0]; cyc(0,0,0,0,"[REQ_LINK_REG_DST]"); end
    // id stall / flush
    for(i=0;i<10;i=i+1) begin rnd; cyc(0,0,1,0,"[REQ_ID_STALL_OR_FLUSH] stall"); end
    for(i=0;i<10;i=i+1) begin rnd; cyc(0,1,0,0,"[REQ_ID_STALL_OR_FLUSH] flush"); end
    rnd; cyc(0,1,1,0,"[REQ_ID_STALL_OR_FLUSH] both");
    // ex stall holds
    rnd; cyc(0,0,0,0,"load");
    for(i=0;i<6;i=i+1) begin rnd; cyc(0,i[0],i[1],1,"[REQ_EX_STALL]"); end
    rnd; cyc(0,0,0,0,"resume");
    // reset with state
    rnd; cyc(1,0,1,0,"[REQ_RESET] reset stall");
    rnd; cyc(0,0,0,0,"load");
    rnd; cyc(1,1,0,1,"[REQ_RESET] reset flush");
    for(i=0;i<50;i=i+1) begin rnd; cyc(($random&15)==0,$random,$random,$random,"random"); end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

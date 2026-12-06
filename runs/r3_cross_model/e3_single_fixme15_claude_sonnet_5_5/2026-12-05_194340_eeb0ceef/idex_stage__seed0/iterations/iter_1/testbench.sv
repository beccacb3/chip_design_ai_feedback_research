module tb;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0,ID_RegDst=0,ID_ALUSrcImm=0,ID_Movn=0,ID_Movz=0,ID_LLSC=0,ID_MemRead=0,ID_MemWrite=0,ID_MemByte=0,ID_MemHalf=0,ID_MemSignExtend=0,ID_Left=0,ID_Right=0,ID_RegWrite=0,ID_MemtoReg=0,ID_ReverseEndian=0;
  reg [4:0] ID_ALUOp=0,ID_Rs=0,ID_Rt=0;
  reg ID_WantRsByEX=0,ID_NeedRsByEX=0,ID_WantRtByEX=0,ID_NeedRtByEX=0,ID_KernelMode=0,ID_IsBDS=0,ID_Trap=0,ID_TrapCond=0,ID_EX_CanErr=0,ID_M_CanErr=0;
  reg [31:0] ID_RestartPC=0,ID_ReadData1=0,ID_ReadData2=0;
  reg [16:0] ID_SignExtImm=0;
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
  reg e_Link,e_RegDst,e_ALUSrcImm,e_MemRead,e_MemWrite,e_RegWrite;
  reg [4:0] e_ALUOp,e_Rs,e_Rt;
  reg e_WRs,e_NRs,e_WRt,e_NRt,e_Kern,e_BDS,e_Trap,e_EXCE,e_MCE;
  reg [31:0] e_PC,e_D1,e_D2; reg [16:0] e_Imm;
  // ambiguous group (spec does not list explicitly as cleared on ID stall/flush):
  // {Movn,Movz,LLSC,MemByte,MemHalf,MemSE,Left,Right,MemtoReg,RevEnd,TrapCond}
  reg [10:0] e_amb;
  reg [31:0] ext; reg [1:0] elrd;
  integer i;

  function [10:0] id_amb(input dummy);
    id_amb={ID_Movn,ID_Movz,ID_LLSC,ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_MemtoReg,ID_ReverseEndian,ID_TrapCond};
  endfunction
  function [10:0] ex_amb(input dummy);
    ex_amb={EX_Movn,EX_Movz,EX_LLSC,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_MemtoReg,EX_ReverseEndian,EX_TrapCond};
  endfunction

  task c32(input [255:0] tag, input [255:0] nm, input [31:0] g, input [31:0] e);
    begin
      if(g!==e) $fatal(1,"FAIL: %0s %0s got=%h exp=%h",tag,nm,g,e);
    end
  endtask

  task chk(input [255:0] tag);
    begin
      ext={{15{e_Imm[16]}},e_Imm};
      elrd=e_Link?2'b10:(e_RegDst?2'b01:2'b00);
      c32(tag,"Link",{31'b0,EX_Link},{31'b0,e_Link});
      c32(tag,"ALUSrcImm",{31'b0,EX_ALUSrcImm},{31'b0,e_ALUSrcImm});
      c32(tag,"Rs",{27'b0,EX_Rs},{27'b0,e_Rs});
      c32(tag,"Rt",{27'b0,EX_Rt},{27'b0,e_Rt});
      c32(tag,"RestartPC",EX_RestartPC,e_PC);
      c32(tag,"ReadData1",EX_ReadData1,e_D1);
      c32(tag,"ReadData2",EX_ReadData2,e_D2);
      c32(tag,"KernelMode",{31'b0,EX_KernelMode},{31'b0,e_Kern});
      c32(tag,"IsBDS",{31'b0,EX_IsBDS},{31'b0,e_BDS});
      c32(tag,"ALUOp",{27'b0,EX_ALUOp},{27'b0,e_ALUOp});
      c32(tag,"MemRead",{31'b0,EX_MemRead},{31'b0,e_MemRead});
      c32(tag,"MemWrite",{31'b0,EX_MemWrite},{31'b0,e_MemWrite});
      c32(tag,"RegWrite",{31'b0,EX_RegWrite},{31'b0,e_RegWrite});
      c32(tag,"Trap",{31'b0,EX_Trap},{31'b0,e_Trap});
      c32(tag,"EX_CanErr",{31'b0,EX_EX_CanErr},{31'b0,e_EXCE});
      c32(tag,"M_CanErr",{31'b0,EX_M_CanErr},{31'b0,e_MCE});
      c32(tag,"WantRs",{31'b0,EX_WantRsByEX},{31'b0,e_WRs});
      c32(tag,"NeedRs",{31'b0,EX_NeedRsByEX},{31'b0,e_NRs});
      c32(tag,"WantRt",{31'b0,EX_WantRtByEX},{31'b0,e_WRt});
      c32(tag,"NeedRt",{31'b0,EX_NeedRtByEX},{31'b0,e_NRt});
      c32(tag,"AmbGroup",{21'b0,ex_amb(1'b0)},{21'b0,e_amb});
      c32("[REQ_SIGN_EXTEND_IMMEDIATE]",tag,EX_SignExtImm,ext);
      c32("[REQ_LINK_REG_DST]",tag,{30'b0,EX_LinkRegDst},{30'b0,elrd});
      c32("[REQ_EXTRACT_FIELDS]",tag,{27'b0,EX_Rd},{27'b0,ext[15:11]});
      c32("[REQ_EXTRACT_FIELDS]",tag,{27'b0,EX_Shamt},{27'b0,ext[10:6]});
    end
  endtask

  task clr_all; begin
    e_Link=0;e_RegDst=0;e_ALUSrcImm=0;e_MemRead=0;e_MemWrite=0;e_RegWrite=0;
    e_ALUOp=0;e_Rs=0;e_Rt=0;e_WRs=0;e_NRs=0;e_WRt=0;e_NRt=0;e_Kern=0;e_BDS=0;e_Trap=0;e_EXCE=0;e_MCE=0;
    e_PC=0;e_D1=0;e_D2=0;e_Imm=0;e_amb=0;
  end endtask

  task rnd; begin
    {ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite,ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian}=$random;
    ID_ALUOp=$random;ID_Rs=$random;ID_Rt=$random;
    {ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode,ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr}=$random;
    ID_RestartPC=$random;ID_ReadData1=$random;ID_ReadData2=$random;ID_SignExtImm=$random;
  end endtask

  task cyc(input r,input fl,input ist,input es,input [255:0] tag);
    reg [10:0] ia, da;
    begin
      @(negedge clock);
      reset=r;ID_Flush=fl;ID_Stall=ist;EX_Stall=es;
      @(posedge clock); #1;
      if(r) clr_all;
      else if(!es) begin
        e_Link=ID_Link;e_RegDst=ID_RegDst;e_ALUSrcImm=ID_ALUSrcImm;e_Rs=ID_Rs;e_Rt=ID_Rt;
        e_PC=ID_RestartPC;e_D1=ID_ReadData1;e_D2=ID_ReadData2;e_Imm=ID_SignExtImm;
        e_Kern=ID_KernelMode;e_BDS=ID_IsBDS;
        ia=id_amb(1'b0);
        if(ist||fl) begin
          e_ALUOp=0;e_MemRead=0;e_MemWrite=0;e_RegWrite=0;e_Trap=0;e_EXCE=0;e_MCE=0;e_WRs=0;e_NRs=0;e_WRt=0;e_NRt=0;
          // ambiguous signals: DUT must show either cleared or ID value
          da=ex_amb(1'b0);
          if(da!==11'b0 && da!==ia) $fatal(1,"FAIL: %0s ambiguous group neither cleared nor passed: got=%b id=%b",tag,da,ia);
          e_amb=da;
        end else begin
          e_ALUOp=ID_ALUOp;e_MemRead=ID_MemRead;e_MemWrite=ID_MemWrite;e_RegWrite=ID_RegWrite;
          e_Trap=ID_Trap;e_EXCE=ID_EX_CanErr;e_MCE=ID_M_CanErr;
          e_WRs=ID_WantRsByEX;e_NRs=ID_NeedRsByEX;e_WRt=ID_WantRtByEX;e_NRt=ID_NeedRtByEX;
          e_amb=ia;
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
    for(i=0;i<20;i=i+1) begin rnd; cyc(0,0,0,0,"[REQ_NORMAL_PASS_THROUGH]"); end
    // all-ones control
    ID_Link=1;ID_RegDst=1;ID_ALUOp=5'h1f;ID_MemRead=1;ID_MemWrite=1;ID_RegWrite=1;ID_Trap=1;ID_EX_CanErr=1;ID_M_CanErr=1;
    ID_WantRsByEX=1;ID_NeedRsByEX=1;ID_WantRtByEX=1;ID_NeedRtByEX=1;ID_Movn=1;ID_Movz=1;ID_LLSC=1;
    ID_MemByte=1;ID_MemHalf=1;ID_MemSignExtend=1;ID_Left=1;ID_Right=1;ID_MemtoReg=1;ID_ReverseEndian=1;ID_TrapCond=1;ID_KernelMode=1;ID_IsBDS=1;
    cyc(0,0,0,0,"[REQ_NORMAL_PASS_THROUGH] ones");
    // immediates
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
    // directed: all ones with stall / flush
    ID_ALUOp=5'h1f;ID_MemRead=1;ID_MemWrite=1;ID_RegWrite=1;ID_Trap=1;ID_EX_CanErr=1;ID_M_CanErr=1;
    ID_WantRsByEX=1;ID_NeedRsByEX=1;ID_WantRtByEX=1;ID_NeedRtByEX=1;
    cyc(0,0,1,0,"[REQ_ID_STALL_OR_FLUSH] ones stall");
    cyc(0,1,0,0,"[REQ_ID_STALL_OR_FLUSH] ones flush");
    // ex stall holds
    rnd; cyc(0,0,0,0,"load");
    for(i=0;i<6;i=i+1) begin rnd; cyc(0,i[0],i[1],1,"[REQ_EX_STALL]"); end
    rnd; cyc(0,0,0,0,"resume");
    // reset with state
    rnd; cyc(1,0,1,0,"[REQ_RESET] reset stall");
    rnd; cyc(0,0,0,0,"load");
    rnd; cyc(1,1,0,1,"[REQ_RESET] reset flush");
    rnd; cyc(0,0,0,0,"load");
    rnd; cyc(1,0,0,1,"[REQ_RESET] reset ex stall");
    for(i=0;i<100;i=i+1) begin rnd; cyc(($random&15)==0,$random,$random,$random,"[REQ_EX_STALL] random"); end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule

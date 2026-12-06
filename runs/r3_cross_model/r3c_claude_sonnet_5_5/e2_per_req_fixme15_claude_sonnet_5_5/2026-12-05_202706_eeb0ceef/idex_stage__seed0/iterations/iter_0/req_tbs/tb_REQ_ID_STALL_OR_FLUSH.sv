module tb_REQ_ID_STALL_OR_FLUSH;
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
    if (!cond) $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s", msg);
  endtask

  task drive_all;
    ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_ALUOp=5'h15; ID_Movn=1; ID_Movz=1; ID_LLSC=1;
    ID_MemRead=1; ID_MemWrite=1; ID_MemByte=1; ID_MemHalf=1; ID_MemSignExtend=1; ID_Left=1; ID_Right=1;
    ID_RegWrite=1; ID_MemtoReg=1; ID_ReverseEndian=1; ID_Rs=5'h0A; ID_Rt=5'h15;
    ID_WantRsByEX=1; ID_NeedRsByEX=1; ID_WantRtByEX=1; ID_NeedRtByEX=1; ID_KernelMode=1;
    ID_RestartPC=32'hDEADBEEC; ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
    ID_ReadData1=32'h12345678; ID_ReadData2=32'h9ABCDEF0; ID_SignExtImm=17'h0ABCD;
  endtask

  task check_cleared;
    chk(EX_ALUOp==0,"ALUOp not cleared");
    chk(!EX_MemRead,"MemRead not cleared");
    chk(!EX_MemWrite,"MemWrite not cleared");
    chk(!EX_RegWrite,"RegWrite not cleared");
    chk(!EX_MemtoReg,"MemtoReg not cleared");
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
    // normal capture first
    ID_Stall=0; ID_Flush=0;
    @(posedge clock); #1;
    chk(EX_ALUOp==5'h15,"normal ALUOp");
    chk(EX_MemRead && EX_MemWrite && EX_RegWrite && EX_Trap,"normal capture");
    chk(EX_WantRsByEX && EX_NeedRtByEX && EX_EX_CanErr && EX_M_CanErr,"normal capture usage");
    check_data;
    run(1,0); // id_stall: aluop, memread, regwrite, memwrite
    run(0,1); // id_flush
    run(1,1);
    // recover after flush
    @(negedge clock); ID_Stall=0; ID_Flush=0;
    @(posedge clock); #1;
    chk(EX_ALUOp==5'h15 && EX_MemRead && EX_RegWrite,"no recovery after flush");
    run(1,0);
    run(0,1);
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    $finish;
  end
endmodule

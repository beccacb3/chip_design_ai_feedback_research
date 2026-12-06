module tb_REQ_ID_STALL_OR_FLUSH;
  reg clock=0, reset=1, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0; reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0;
  reg ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0; reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [31:0] ID_ReadData1=0, ID_ReadData2=0; reg [16:0] ID_SignExtImm=0;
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

  always #5 clock=~clock;

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s", m);
  endtask

  task drive(input [4:0] op, input mr, input mw, input rw);
    begin
      @(negedge clock);
      ID_ALUOp=op; ID_MemRead=mr; ID_MemWrite=mw; ID_RegWrite=rw;
      ID_Trap=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_WantRsByEX=1; ID_NeedRsByEX=1; ID_WantRtByEX=1; ID_NeedRtByEX=1;
      ID_Rs=5'h13; ID_Rt=5'h0A; ID_RestartPC=$random; ID_ReadData1=$random; ID_ReadData2=$random;
      ID_SignExtImm=$random;
    end
  endtask

  task check_cleared;
    begin
      #1;
      if (EX_ALUOp!==0) fail("ALUOp not cleared");
      if (EX_MemRead!==0) fail("MemRead not cleared");
      if (EX_MemWrite!==0) fail("MemWrite not cleared");
      if (EX_RegWrite!==0) fail("RegWrite not cleared");
      if (EX_Trap!==0) fail("Trap not cleared");
      if (EX_EX_CanErr!==0) fail("EX_CanErr not cleared");
      if (EX_M_CanErr!==0) fail("M_CanErr not cleared");
      if (EX_WantRsByEX!==0 || EX_NeedRsByEX!==0 || EX_WantRtByEX!==0 || EX_NeedRtByEX!==0)
        fail("register-usage not cleared");
      if (EX_RestartPC!==ID_RestartPC) fail("RestartPC not captured");
      if (EX_ReadData1!==ID_ReadData1) fail("ReadData1 not captured");
      if (EX_ReadData2!==ID_ReadData2) fail("ReadData2 not captured");
      if (EX_Rs!==ID_Rs || EX_Rt!==ID_Rt) fail("Rs/Rt not captured");
    end
  endtask

  task normal(input [4:0] op, input mr, input mw, input rw);
    begin
      drive(op,mr,mw,rw);
      @(posedge clock); #1;
      if (EX_ALUOp!==op || EX_MemRead!==mr || EX_MemWrite!==mw || EX_RegWrite!==rw)
        fail("normal capture mismatch");
      if (EX_Trap!==1 || EX_EX_CanErr!==1 || EX_M_CanErr!==1 || EX_WantRsByEX!==1 || EX_NeedRtByEX!==1)
        fail("normal capture of flags mismatch");
    end
  endtask

  task hazard(input st, input fl, input [4:0] op, input mr, input mw, input rw);
    begin
      drive(op,mr,mw,rw);
      ID_Stall=st; ID_Flush=fl;
      @(posedge clock); check_cleared;
      @(negedge clock); ID_Stall=0; ID_Flush=0;
    end
  endtask

  initial begin
    repeat(2) @(negedge clock);
    reset=0;
    normal(5'h1F,1,1,1);
    hazard(1,0,5'h1F,1,1,1);   // id_stall_active
    normal(5'h15,0,0,0);
    hazard(0,1,5'h1F,1,1,1);   // id_flush_active
    normal(5'h0A,0,0,0);
    hazard(1,0,5'h1A,0,0,0);   // stall_with_aluop
    normal(5'h01,0,0,0);
    hazard(0,1,5'h00,1,0,0);   // flush_with_memread
    normal(5'h01,0,0,0);
    hazard(1,0,5'h00,0,0,1);   // stall_with_register_write
    normal(5'h01,0,0,0);
    hazard(0,1,5'h00,0,1,0);   // flush_with_memory_write
    normal(5'h01,0,0,0);
    hazard(1,1,5'h1F,1,1,1);   // both
    normal(5'h07,1,1,1);
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    $finish;
  end
endmodule

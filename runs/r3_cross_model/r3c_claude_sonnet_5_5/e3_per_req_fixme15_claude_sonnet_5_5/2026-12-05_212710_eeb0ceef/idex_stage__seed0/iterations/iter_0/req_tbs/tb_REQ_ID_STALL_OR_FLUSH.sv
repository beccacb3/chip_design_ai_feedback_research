module tb_REQ_ID_STALL_OR_FLUSH;
  reg clock = 0, reset = 0, ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
  reg ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg;
  reg ID_ReverseEndian, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
  reg ID_KernelMode, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [4:0] ID_ALUOp, ID_Rs, ID_Rt;
  reg [31:0] ID_RestartPC, ID_ReadData1, ID_ReadData2;
  reg [16:0] ID_SignExtImm;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte;
  wire EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode, EX_IsBDS;
  wire EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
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

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s", m);
  endtask

  task drive_all_ones;
    begin
      ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_ALUOp=5'h1F; ID_Movn=1; ID_Movz=1; ID_LLSC=1;
      ID_MemRead=1; ID_MemWrite=1; ID_MemByte=1; ID_MemHalf=1; ID_MemSignExtend=1; ID_Left=1;
      ID_Right=1; ID_RegWrite=1; ID_MemtoReg=1; ID_ReverseEndian=1; ID_Rs=5'h15; ID_Rt=5'h0A;
      ID_WantRsByEX=1; ID_NeedRsByEX=1; ID_WantRtByEX=1; ID_NeedRtByEX=1; ID_KernelMode=1;
      ID_RestartPC=32'hDEADBEE0; ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_ReadData1=32'h12345678; ID_ReadData2=32'h9ABCDEF0; ID_SignExtImm=17'h0ABCD;
    end
  endtask

  task check_cleared(input [255:0] n);
    begin
      if (EX_ALUOp!==0) fail("ALUOp not cleared");
      if (EX_MemRead!==0) fail("MemRead not cleared");
      if (EX_MemWrite!==0) fail("MemWrite not cleared");
      if (EX_MemByte!==0 || EX_MemHalf!==0 || EX_MemSignExtend!==0) fail("mem attr not cleared");
      if (EX_RegWrite!==0) fail("RegWrite not cleared");
      if (EX_MemtoReg!==0) fail("MemtoReg not cleared");
      if (EX_Trap!==0) fail("Trap not cleared");
      if (EX_EX_CanErr!==0 || EX_M_CanErr!==0) fail("CanErr not cleared");
      if (EX_WantRsByEX!==0 || EX_NeedRsByEX!==0 || EX_WantRtByEX!==0 || EX_NeedRtByEX!==0)
        fail("reg usage not cleared");
      if (EX_RestartPC!==32'hDEADBEE0) fail("RestartPC not captured");
      if (EX_ReadData1!==32'h12345678 || EX_ReadData2!==32'h9ABCDEF0) fail("ReadData not captured");
      if (EX_Rs!==5'h15 || EX_Rt!==5'h0A) fail("Rs/Rt not captured");
    end
  endtask

  task run(input st, input fl, input [255:0] n);
    begin
      @(negedge clock);
      reset=0; EX_Stall=0; ID_Stall=0; ID_Flush=0;
      drive_all_ones;
      @(negedge clock); // normal capture
      if (EX_ALUOp!==5'h1F || EX_MemRead!==1 || EX_RegWrite!==1 || EX_MemWrite!==1 || EX_Trap!==1)
        fail("baseline capture failed");
      ID_Stall=st; ID_Flush=fl;
      @(negedge clock);
      check_cleared(n);
      ID_Stall=0; ID_Flush=0;
    end
  endtask

  initial begin
    drive_all_ones;
    reset=1;
    @(negedge clock); @(negedge clock);
    run(1,0,"id_stall_active");
    run(0,1,"id_flush_active");
    run(1,0,"id_stall_with_aluop");
    run(0,1,"id_flush_with_memread");
    run(1,0,"stall_with_register_write");
    run(0,1,"flush_with_memory_write");
    run(1,1,"both");
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    $finish;
  end
endmodule

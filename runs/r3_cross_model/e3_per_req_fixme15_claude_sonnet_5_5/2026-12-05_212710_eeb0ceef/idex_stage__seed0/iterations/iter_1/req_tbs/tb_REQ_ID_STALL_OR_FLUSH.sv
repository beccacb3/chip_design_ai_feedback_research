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

  reg [255:0] scen;

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s: %0s", scen, m);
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

  // Signals that must clear on stall/flush
  task check_cleared;
    begin
      if (EX_ALUOp!==5'h0) fail("ALUOp not cleared");
      if (EX_MemRead!==1'b0) fail("MemRead not cleared");
      if (EX_MemWrite!==1'b0) fail("MemWrite not cleared");
      if (EX_RegWrite!==1'b0) fail("RegWrite not cleared");
      if (EX_MemtoReg!==1'b0) fail("MemtoReg not cleared");
      if (EX_Trap!==1'b0) fail("Trap not cleared");
      if (EX_EX_CanErr!==1'b0) fail("EX_CanErr not cleared");
      if (EX_M_CanErr!==1'b0) fail("M_CanErr not cleared");
      if (EX_WantRsByEX!==1'b0) fail("WantRs not cleared");
      if (EX_NeedRsByEX!==1'b0) fail("NeedRs not cleared");
      if (EX_WantRtByEX!==1'b0) fail("WantRt not cleared");
      if (EX_NeedRtByEX!==1'b0) fail("NeedRt not cleared");
    end
  endtask

  // Signals that still capture ID inputs
  task check_captured;
    begin
      if (EX_RestartPC!==32'hDEADBEE0) fail("RestartPC not captured");
      if (EX_ReadData1!==32'h12345678) fail("ReadData1 not captured");
      if (EX_ReadData2!==32'h9ABCDEF0) fail("ReadData2 not captured");
      if (EX_Rs!==5'h15) fail("Rs not captured");
      if (EX_Rt!==5'h0A) fail("Rt not captured");
      if (EX_Link!==1'b1) fail("Link not captured");
      if (EX_ALUSrcImm!==1'b1) fail("ALUSrcImm not captured");
      if (EX_Movn!==1'b1) fail("Movn not captured");
      if (EX_Movz!==1'b1) fail("Movz not captured");
      if (EX_LLSC!==1'b1) fail("LLSC not captured");
      if (EX_MemByte!==1'b1) fail("MemByte not captured");
      if (EX_MemHalf!==1'b1) fail("MemHalf not captured");
      if (EX_MemSignExtend!==1'b1) fail("MemSignExtend not captured");
      if (EX_Left!==1'b1) fail("Left not captured");
      if (EX_Right!==1'b1) fail("Right not captured");
      if (EX_ReverseEndian!==1'b1) fail("ReverseEndian not captured");
      if (EX_KernelMode!==1'b1) fail("KernelMode not captured");
      if (EX_IsBDS!==1'b1) fail("IsBDS not captured");
      if (EX_TrapCond!==1'b1) fail("TrapCond not captured");
    end
  endtask

  task check_normal;
    begin
      if (EX_ALUOp!==5'h1F) fail("normal ALUOp");
      if (EX_MemRead!==1'b1) fail("normal MemRead");
      if (EX_MemWrite!==1'b1) fail("normal MemWrite");
      if (EX_RegWrite!==1'b1) fail("normal RegWrite");
      if (EX_MemtoReg!==1'b1) fail("normal MemtoReg");
      if (EX_Trap!==1'b1) fail("normal Trap");
      if (EX_EX_CanErr!==1'b1 || EX_M_CanErr!==1'b1) fail("normal CanErr");
      if (EX_WantRsByEX!==1'b1 || EX_NeedRsByEX!==1'b1 ||
          EX_WantRtByEX!==1'b1 || EX_NeedRtByEX!==1'b1) fail("normal reg usage");
      check_captured;
    end
  endtask

  task run(input st, input fl, input [255:0] n);
    begin
      scen = n;
      @(negedge clock);
      reset=0; EX_Stall=0; ID_Stall=0; ID_Flush=0;
      drive_all_ones;
      @(negedge clock);
      check_normal;
      ID_Stall=st; ID_Flush=fl;
      @(negedge clock);
      check_cleared;
      check_captured;
      ID_Stall=0; ID_Flush=0;
      @(negedge clock);
      check_normal; // normal capture resumes
    end
  endtask

  initial begin
    scen = "init";
    drive_all_ones;
    reset=1;
    @(negedge clock); @(negedge clock);
    reset=0;
    run(1,0,"id_stall_active");
    run(0,1,"id_flush_active");
    run(1,0,"id_stall_with_aluop");
    run(0,1,"id_flush_with_memread");
    run(1,0,"stall_with_register_write");
    run(0,1,"flush_with_memory_write");
    run(1,1,"stall_and_flush");
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    $finish;
  end
endmodule

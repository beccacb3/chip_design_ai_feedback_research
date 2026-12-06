module tb_REQ_RESET;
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
        $fatal(1, "FAIL: [REQ_RESET] control bits not zero");
      if (EX_ALUOp !== 0 || EX_Rs !== 0 || EX_Rt !== 0)
        $fatal(1, "FAIL: [REQ_RESET] ALUOp/Rs/Rt not zero");
      if (EX_RestartPC !== 0 || EX_ReadData1 !== 0 || EX_ReadData2 !== 0)
        $fatal(1, "FAIL: [REQ_RESET] data/PC not zero");
      if (EX_LinkRegDst !== 0 || EX_SignExtImm !== 0 || EX_Rd !== 0 || EX_Shamt !== 0)
        $fatal(1, "FAIL: [REQ_RESET] derived outputs not zero");
    end
  endtask

  task load_data;
    begin
      @(negedge clock);
      reset=0; ID_Flush=0; ID_Stall=0; EX_Stall=0;
      drive_ones;
      @(negedge clock);
      if (EX_RestartPC !== 32'hDEADBEEF || EX_ReadData1 !== 32'h12345678)
        $fatal(1, "FAIL: [REQ_RESET] setup load failed");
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
    $finish;
  end
endmodule
